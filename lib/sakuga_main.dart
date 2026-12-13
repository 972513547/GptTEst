import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:get_storage/get_storage.dart';

import 'booru/booru_api.dart';
import 'booru/site_settings.dart';
import 'booru/booru_player.dart';
import 'booru/hypn_settings.dart';
import 'booru/quick_tags_download.dart';
import 'package:i_iwara/app/ui/widgets/glass/liquid_glass_material.dart';
import 'package:i_iwara/app/ui/widgets/cached_list_image.dart';
import 'package:i_iwara/app/ui/widgets/media_waterfall_grid.dart';

ThemeData hypnDarkTheme(){
  final scheme=ColorScheme.fromSeed(seedColor:const Color(0xfff89032),brightness:Brightness.dark);
  return ThemeData(colorScheme:scheme,useMaterial3:true,scaffoldBackgroundColor:scheme.surface,cardTheme:CardThemeData(color:scheme.surfaceContainerLow),dialogTheme:DialogThemeData(backgroundColor:scheme.surfaceContainerHigh),listTileTheme:ListTileThemeData(textColor:scheme.onSurface,iconColor:scheme.onSurfaceVariant),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:scheme.surfaceContainerHighest),popupMenuTheme:PopupMenuThemeData(color:scheme.surfaceContainerHigh),bottomSheetTheme:BottomSheetThemeData(backgroundColor:scheme.surfaceContainerHigh),drawerTheme:DrawerThemeData(backgroundColor:scheme.surfaceContainerLow));
}
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await GetStorage.init();
  glassMaterialMode.value=(GetStorage().read<bool>('hypn.glass')??true)?GlassMaterialMode.liquid:GlassMaterialMode.material;
  runApp(wrapLiquidGlassApplication(child:GlassMaterialScope(child:ValueListenableBuilder<String>(valueListenable:themeChoice,builder:(_,mode,child)=>MaterialApp(title: 'Hypn Client',locale:const Locale('zh','CN'),supportedLocales:const [Locale('zh','CN'),Locale('en','US')],localizationsDelegates:GlobalMaterialLocalizations.delegates, theme: ThemeData(colorSchemeSeed:const Color(0xfff89032),useMaterial3:true), darkTheme: hypnDarkTheme(),themeMode:hypnTheme,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(platformBrightness:Theme.of(context).brightness),child:child!), home: const Feed())))));
}
class Feed extends StatefulWidget {
  const Feed({super.key});
  @override State<Feed> createState()=>_FeedState();
}
class _FeedState extends State<Feed> {
  final search=TextEditingController();
  final scroll=ScrollController();
  final store=GetStorage();
  BooruSite site=currentSite();
  List<Post> posts=[];
  int page=1, generation=0;
  int? total;
  bool counting=false;
  String? countAttempt;
  bool hasNext=false;
  String activeQuery='';
  bool loading=false, ended=false, favorites=false, history=false;
  String? error;
  @override void initState(){super.initState();load(reset:true);}
  @override void dispose(){search.dispose();scroll.dispose();super.dispose();}
  int? get lastPage=>total==null?null:((total!+booruPageSize-1)~/booruPageSize).clamp(1,2147483647).toInt();
  Future<void> load({bool reset=false,int? targetPage}) async {
    if(favorites||history)return;
    if(reset){activeQuery=search.text.trim();total=null;page=1;hasNext=false;countAttempt=null;counting=false;}
    final target=reset?1:(targetPage??page);
    if(target<1||(!reset&&lastPage!=null&&target>lastPage!))return;
    if(loading&&!reset&&targetPage==null)return;
    final token=++generation;
    setState((){loading=true;error=null;posts=[];page=target;hasNext=false;});
    if(scroll.hasClients)scroll.jumpTo(0);
    try {
      final result=await fetchBooruPage(site,activeQuery,target);
      if(!mounted||token!=generation)return;
      setState((){
        posts=result.posts;
        total=result.total??total;
        if(total==null&&result.rawCount>0&&result.rawCount<booruPageSize){
          total=(target-1)*booruPageSize+result.rawCount;
        }else if(total==null&&target==1&&result.rawCount==0){total=0;}
        hasNext=total!=null?target*booruPageSize<total!:result.rawCount>=booruPageSize;
        ended=!hasNext;
      });
      if(total==null)unawaited(resolveTotal(token));
    } catch(e){if(mounted&&token==generation)setState(()=>error=e.toString());}
    finally{if(mounted&&token==generation)setState(()=>loading=false);}
  }
  Future<void> resolveTotal(int token)async{
    final query=activeQuery;
    final selectedSite=site;
    final key='${selectedSite.id}:$query';
    if(countAttempt==key)return;
    setState((){countAttempt=key;counting=true;});
    final result=await fetchBooruTotal(selectedSite,query);
    if(!mounted||site.id!=selectedSite.id||activeQuery!=query||countAttempt!=key)return;
    setState((){
      counting=false;
      if(result!=null&&(result>=(page-1)*booruPageSize+posts.length)){
        total=result;
        hasNext=page*booruPageSize<result;
        ended=!hasNext;
      }
    });
  }
  Future<void> searchTag(String tag)async{
    if(!mounted)return;
    setState((){favorites=false;history=false;search.text=tag;});
    FocusScope.of(context).unfocus();
    await load(reset:true);
  }
  Future<void> jumpPage()async{
    final controller=TextEditingController(text:'$page');
    final requested=await showDialog<int>(context:context,builder:(c)=>AlertDialog(title:const Text('跳转页码'),content:TextField(controller:controller,keyboardType:TextInputType.number,autofocus:true,decoration:InputDecoration(labelText:'页码',helperText:lastPage==null?'输入大于 0 的页码':'1 - ${lastPage!}'),onSubmitted:(v){final n=int.tryParse(v);if(n!=null&&n>0&&(lastPage==null||n<=lastPage!))Navigator.pop(c,n);}),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('取消')),FilledButton(onPressed:(){final n=int.tryParse(controller.text);if(n!=null&&n>0&&(lastPage==null||n<=lastPage!))Navigator.pop(c,n);},child:const Text('跳转'))]));
    controller.dispose();
    if(mounted&&requested!=null)await load(targetPage:requested);
  }
  Widget pagination(){
    final count=total;
    final remaining=count==null?null:(count-page*booruPageSize).clamp(0,count).toInt();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),child:Align(alignment:Alignment.centerLeft,child:Text(count==null?(counting?'正在获取筛选总数… · 本页 ${posts.length} 项':'筛选总数：网站未提供 · 本页 ${posts.length} 项'):'筛选结果：$count 项 · 本页 ${posts.length} 项 · 后续 ${remaining!} 项',style:Theme.of(context).textTheme.bodySmall))),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        IconButton(tooltip:'首页',onPressed:loading||page==1?null:()=>load(targetPage:1),icon:const Icon(Icons.first_page)),
        IconButton(tooltip:'上一页',onPressed:loading||page==1?null:()=>load(targetPage:page-1),icon:const Icon(Icons.chevron_left)),
        TextButton(onPressed:loading?null:jumpPage,child:Text(lastPage==null?'$page / ? 页':'$page / ${lastPage!} 页')),
        IconButton(tooltip:'下一页',onPressed:loading||!hasNext?null:()=>load(targetPage:page+1),icon:const Icon(Icons.chevron_right)),
        IconButton(tooltip:'末页',onPressed:loading||lastPage==null||page==lastPage?null:()=>load(targetPage:lastPage!),icon:const Icon(Icons.last_page)),
      ]),
    ]);
  }
  Future<void> openSettings()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>const SiteSettings()));if(!mounted)return;setState((){site=currentSite();favorites=false;history=false;search.clear();});load(reset:true);}
  List<Post> saved()=> (store.read<List>(site.key('favorites'))??[]).whereType<Map>().map((e)=>Post(site,Map<String,dynamic>.from(e))).toList();
  @override Widget build(BuildContext context){
    final items=history?(store.read<List>(site.key('history'))??[]).whereType<Map>().map((e)=>Post(site,Map<String,dynamic>.from(e))).toList():favorites?saved():posts;
    return Scaffold(drawer:Drawer(child:SafeArea(child:ListView(children:[DrawerHeader(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.animation,size:46),const Text('Hypn Client',style:TextStyle(fontSize:24)),Text(site.name)])),ListTile(leading:const Icon(Icons.home),title:const Text('首页'),onTap:(){Navigator.pop(context);setState((){favorites=false;history=false;});}),ListTile(leading:const Icon(Icons.favorite_border),title:const Text('收藏'),onTap:(){Navigator.pop(context);setState((){favorites=true;history=false;});}),ListTile(leading:const Icon(Icons.settings),title:const Text('设置'),onTap:(){Navigator.pop(context);Navigator.push(context,MaterialPageRoute(builder:(_)=>const HypnSettings())).then((_) {if(mounted){setState((){site=currentSite();favorites=false;history=false;});load(reset:true);}});}),ListTile(leading:const Icon(Icons.person_outline),title:const Text('我的'),onTap:(){Navigator.pop(context);Navigator.push(context,MaterialPageRoute(builder:(_)=>HypnMe(favorites:(){if(mounted)setState((){favorites=true;history=false;});},history:(){if(mounted)setState((){history=true;favorites=false;});}))).then((_) {if(mounted)setState((){});});})]))),appBar:AppBar(title:Text(site.name),actions:[IconButton(icon:const Icon(Icons.language),onPressed:openSettings),
      IconButton(icon:Icon(favorites?Icons.home:Icons.favorite_outline),onPressed:(){setState(()=>favorites=!favorites);if(!favorites&&!history&&posts.isEmpty)load(reset:true);}),
    ]),body:Column(children:[
      if(!favorites&&!history) Padding(padding:const EdgeInsets.all(12),child:TextField(controller:search,textInputAction:TextInputAction.search,onSubmitted:(_)=>load(reset:true),decoration:InputDecoration(hintText:'搜索作画标签 / 原画师',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(icon:const Icon(Icons.arrow_forward),onPressed:()=>load(reset:true))))),
      if(!favorites&&!history)QuickSearchTags(key:ValueKey(site.id),siteId:site.id,currentQuery:search.text.trim(),onSearch:(tag){search.text=tag;FocusScope.of(context).unfocus();load(reset:true);}),
      if(!favorites&&!history&&error==null&&!loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(8),child:Text('本页没有匹配结果')),
      if(!favorites&&!history&&error!=null) ListTile(title:Text(error!),trailing:TextButton(onPressed:()=>load(),child:const Text('重试'))),
      Expanded(child:RefreshIndicator(onRefresh:()=>load(targetPage:page),child:CustomScrollView(controller:scroll,physics:const AlwaysScrollableScrollPhysics(),slivers:[SliverPadding(padding:const EdgeInsets.all(8),sliver:MediaWaterfallSliver(crossAxisCount:store.read<int>('hypn.columns')??2,itemCount:items.length,itemBuilder:(context,i,width){
        final p=items[i];
        return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:()async{final tag=await Navigator.push<String>(context,MaterialPageRoute<String>(builder:(_)=>Detail(post:p)));if(!mounted)return;if(tag!=null&&tag.isNotEmpty){await searchTag(tag);}else{setState((){});}},child:AspectRatio(aspectRatio:1.25,child:Stack(fit:StackFit.expand,children:[
          CachedListImage(imageUrl:p.preview.isEmpty?p.file:p.preview,httpHeaders:p.site.headers,fit:BoxFit.cover,placeholder:(_,__)=>const Center(child:CircularProgressIndicator()),errorWidget:(_,__,___)=>const Center(child:Icon(Icons.broken_image))),
          if(p.video)const Center(child:Icon(Icons.play_circle_fill,size:42,color:Colors.white)),
          Align(alignment:Alignment.bottomCenter,child:Container(color:Colors.black54,padding:const EdgeInsets.all(5),width:double.infinity,child:Text(p.tags,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white))))
        ]))));
      }))]))),
      if(!favorites&&!history&&loading)const LinearProgressIndicator(),
      if(!favorites&&!history)pagination()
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
  List<Map<String,dynamic>> get saved=>(store.read<List>(p.site.key('favorites'))??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
  bool get favorite=>saved.any((e)=>'${e['id']}'==p.id);
  @override void initState(){super.initState();final recent=(store.read<List>(p.site.key('history'))??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).where((e)=>'${e['id']}'!=p.id).toList();recent.insert(0,p.data);unawaited(store.write(p.site.key('history'),recent.take(200).toList()));if(p.video){player=Player();controller=VideoController(player!);unawaited(open());}}
  Future<void> open() async{try{await player!.setPlaylistMode(PlaylistMode.single);final resume=store.read<int>(p.site.key('resume.${p.id}'))??0;await player!.setRate(store.read<double>('hypn.rate')??1.0);await player!.open(Media(p.file,httpHeaders:p.site.headers),play:store.read<bool>('hypn.autoplay')??true);if(resume>0&&(store.read<bool>('hypn.resume')??true)){await player!.seek(Duration(milliseconds:resume));}}catch(e){if(mounted)setState(()=>message=e.toString());}}
  @override void dispose(){player?.dispose();super.dispose();}
  Future<void> toggle() async {final list=saved;if(favorite){list.removeWhere((e)=>'${e['id']}'==p.id);}else{list.add(p.data);}await store.write(p.site.key('favorites'),list);if(mounted)setState((){});}
  Future<void> download() async {
    setState(()=>downloading=true);
    final client=HttpClient()..connectionTimeout=const Duration(seconds:20);
    File? temp;
    try{
      final uri=Uri.parse(p.file);
      final req=await client.getUrl(uri);p.site.headers.forEach(req.headers.set);
      final res=await req.close();
      if(res.statusCode!=200)throw HttpException('HTTP ${res.statusCode}');
      final folder=await downloadFolder();
      await folder.create(recursive:true);
      final ext=RegExp(r'\.[a-zA-Z0-9]{1,6}$').firstMatch(uri.path)?.group(0)??'.bin';
      final target=File('${folder.path}/sakuga_${p.site.id}_${p.id}$ext');
      temp=File('${target.path}.part');
      await res.pipe(temp.openWrite());
      await temp.rename(target.path);
      if(mounted)setState(()=>message='已保存：${target.path}');
    }catch(e){if(temp!=null&&await temp.exists())await temp.delete();if(mounted)setState(()=>message=e.toString());}
    finally{client.close(force:true);if(mounted)setState(()=>downloading=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text('#${p.id}'),actions:[IconButton(onPressed:toggle,icon:Icon(favorite?Icons.favorite:Icons.favorite_border)),IconButton(onPressed:downloading?null:download,icon:const Icon(Icons.download))]),body:ListView(children:[
    AspectRatio(aspectRatio:16/9,child:controller!=null?BooruPlayer(controller:controller!,title:'#${p.id}',resumeKey:p.site.key('resume.${p.id}'),mediaUrl:p.file,headers:p.site.headers):InteractiveViewer(child:Image.network(p.file,headers:p.site.headers,fit:BoxFit.contain))),
    if(downloading)const LinearProgressIndicator(),
    if(message!=null)Padding(padding:const EdgeInsets.all(12),child:Text(message!)),
    ListTile(title:Text('评分：${p.data['score']??'-'}'),subtitle:Text('${p.data['width']??'-'} × ${p.data['height']??'-'}')),
    Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:6,runSpacing:6,children:p.tags.split(RegExp(r'\s+')).where((s)=>s.isNotEmpty).toSet().map((s)=>ActionChip(label:Text(s),onPressed:()=>Navigator.pop(context,s))).toList())),
    Padding(padding:const EdgeInsets.all(12),child:SelectableText('来源：${p.data['source']??''}'))
  ]));
}
