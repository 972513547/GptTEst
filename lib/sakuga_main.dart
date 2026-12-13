import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';

const base = 'https://www.sakugabooru.com';
const headers = {'User-Agent': 'SakugaClient/0.1 (Android)', 'Referer': base};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await GetStorage.init();
  runApp(MaterialApp(title: 'Sakuga Client', theme: ThemeData.dark(useMaterial3: true), home: const Feed()));
}
class Post {
  final Map<String,dynamic> data;
  Post(this.data);
  String get id => '${data['id']}';
  String get tags => '${data['tags'] ?? ''}';
  String url(String key) {
    final value = data[key]?.toString() ?? '';
    if (value.isEmpty) return '';
    final uri = Uri.parse(base).resolve(value);
    return uri.scheme == 'https' ? uri.toString() : '';
  }
  String get file => url('file_url');
  String get preview => url('preview_url').isNotEmpty ? url('preview_url') : url('sample_url');
  bool get video => RegExp(r'\.(mp4|webm|m4v|mov)$',caseSensitive:false).hasMatch(Uri.tryParse(file)?.path ?? '');
}
Future<List<Post>> fetchPosts(String tags,int page) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds:20);
  try {
    final req = await client.getUrl(Uri.parse('$base/post.json').replace(queryParameters: {'tags':tags,'page':'$page','limit':'24'}));
    headers.forEach(req.headers.set);
    final response = await req.close().timeout(const Duration(seconds:30));
    if(response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}');
    final decoded = jsonDecode(await response.transform(utf8.decoder).join());
    final rows = decoded is List ? decoded : (decoded as Map)['posts'] as List;
    return rows.whereType<Map>().map((e)=>Post(Map<String,dynamic>.from(e))).where((p)=>p.file.isNotEmpty).toList();
  } finally {client.close(force:true);}
}
class Feed extends StatefulWidget {
  const Feed({super.key});
  @override State<Feed> createState()=>_FeedState();
}
class _FeedState extends State<Feed> {
  final search=TextEditingController();
  final scroll=ScrollController();
  final store=GetStorage();
  List<Post> posts=[];
  int page=1, generation=0;
  bool loading=false, ended=false, favorites=false;
  String? error;
  @override void initState(){super.initState();scroll.addListener((){if(scroll.position.extentAfter<500) load();});load();}
  @override void dispose(){search.dispose();scroll.dispose();super.dispose();}
  Future<void> load({bool reset=false}) async {
    if(favorites)return;
    if(!reset && (loading||ended))return;
    if(reset){generation++;page=1;posts=[];ended=false;}
    final token=generation;
    setState((){loading=true;error=null;});
    try {
      final result=await fetchPosts(search.text.trim(),page);
      if(!mounted||token!=generation)return;
      setState((){final existing=posts.map((p)=>p.id).toSet();posts.addAll(result.where((p)=>existing.add(p.id)));page++;ended=result.isEmpty;});
    } catch(e){if(mounted&&token==generation)setState(()=>error=e.toString());}
    finally{if(mounted&&token==generation)setState(()=>loading=false);}
  }
  List<Post> saved()=> (store.read<List>('favorites')??[]).whereType<Map>().map((e)=>Post(Map<String,dynamic>.from(e))).toList();
  @override Widget build(BuildContext context){
    final items=favorites?saved():posts;
    return Scaffold(appBar:AppBar(title:const Text('Sakuga Client'),actions:[
      IconButton(icon:Icon(favorites?Icons.home:Icons.favorite_outline),onPressed:(){setState(()=>favorites=!favorites);if(!favorites&&posts.isEmpty)load(reset:true);}),
    ]),body:Column(children:[
      if(!favorites) Padding(padding:const EdgeInsets.all(12),child:TextField(controller:search,textInputAction:TextInputAction.search,onSubmitted:(_)=>load(reset:true),decoration:InputDecoration(hintText:'搜索作画标签 / 原画师',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(icon:const Icon(Icons.arrow_forward),onPressed:()=>load(reset:true))))),
      if(!favorites&&error!=null) ListTile(title:Text(error!),trailing:TextButton(onPressed:()=>load(),child:const Text('重试'))),
      Expanded(child:RefreshIndicator(onRefresh:()=>load(reset:true),child:GridView.builder(controller:scroll,physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(8),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.25,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:items.length,itemBuilder:(context,i){
        final p=items[i];
        return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>Detail(post:p)));if(mounted)setState((){});},child:Stack(fit:StackFit.expand,children:[
          Image.network(p.preview.isEmpty?p.file:p.preview,headers:headers,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image))),
          if(p.video)const Center(child:Icon(Icons.play_circle_fill,size:42,color:Colors.white)),
          Align(alignment:Alignment.bottomCenter,child:Container(color:Colors.black54,padding:const EdgeInsets.all(5),width:double.infinity,child:Text(p.tags,maxLines:1,overflow:TextOverflow.ellipsis)))
        ])));
      }))),
      if(!favorites&&loading)const LinearProgressIndicator(),
      if(!favorites&&!loading&&!ended)TextButton(onPressed:()=>load(),child:const Text('加载更多'))
    ]));
  }
}
class Detail extends StatefulWidget {
  final Post post;
  const Detail({super.key,required this.post});
  @override State<Detail> createState()=>_DetailState();
}
class _DetailState extends State<Detail>{
  Player? player;
  VideoController? controller;
  final store=GetStorage();
  bool downloading=false;
  String? message;
  Post get p=>widget.post;
  List<Map<String,dynamic>> get saved=>(store.read<List>('favorites')??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
  bool get favorite=>saved.any((e)=>'${e['id']}'==p.id);
  @override void initState(){super.initState();if(p.video){player=Player();controller=VideoController(player!);unawaited(open());}}
  Future<void> open() async{try{await player!.setPlaylistMode(PlaylistMode.single);await player!.open(Media(p.file,httpHeaders:headers));}catch(e){if(mounted)setState(()=>message=e.toString());}}
  @override void dispose(){player?.dispose();super.dispose();}
  Future<void> toggle() async {final list=saved;if(favorite){list.removeWhere((e)=>'${e['id']}'==p.id);}else{list.add(p.data);}await store.write('favorites',list);if(mounted)setState((){});}
  Future<void> download() async {
    setState(()=>downloading=true);
    final client=HttpClient()..connectionTimeout=const Duration(seconds:20);
    File? temp;
    try{
      final uri=Uri.parse(p.file);
      final req=await client.getUrl(uri);headers.forEach(req.headers.set);
      final res=await req.close();
      if(res.statusCode!=200)throw HttpException('HTTP ${res.statusCode}');
      final dir=await getExternalStorageDirectory()??await getApplicationDocumentsDirectory();
      final folder=await Directory('${dir.path}/Downloads').create(recursive:true);
      final ext=RegExp(r'\.[a-zA-Z0-9]{1,6}$').firstMatch(uri.path)?.group(0)??'.bin';
      final target=File('${folder.path}/sakuga_${p.id}$ext');
      temp=File('${target.path}.part');
      await res.pipe(temp.openWrite());
      await temp.rename(target.path);
      if(mounted)setState(()=>message='已保存：${target.path}');
    }catch(e){if(temp!=null&&await temp.exists())await temp.delete();if(mounted)setState(()=>message=e.toString());}
    finally{client.close(force:true);if(mounted)setState(()=>downloading=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text('#${p.id}'),actions:[IconButton(onPressed:toggle,icon:Icon(favorite?Icons.favorite:Icons.favorite_border)),IconButton(onPressed:downloading?null:download,icon:const Icon(Icons.download))]),body:ListView(children:[
    AspectRatio(aspectRatio:16/9,child:controller!=null?Video(controller:controller!):InteractiveViewer(child:Image.network(p.file,headers:headers,fit:BoxFit.contain))),
    if(downloading)const LinearProgressIndicator(),
    if(message!=null)Padding(padding:const EdgeInsets.all(12),child:Text(message!)),
    ListTile(title:Text('评分：${p.data['score']??'-'}'),subtitle:Text('${p.data['width']??'-'} × ${p.data['height']??'-'}')),
    Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:6,runSpacing:6,children:p.tags.split(' ').where((s)=>s.isNotEmpty).map((s)=>Chip(label:Text(s))).toList())),
    Padding(padding:const EdgeInsets.all(12),child:SelectableText('来源：${p.data['source']??''}'))
  ]));
}
