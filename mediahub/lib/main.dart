import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() { WidgetsFlutterBinding.ensureInitialized(); MediaKit.ensureInitialized(); runApp(const MediaApp()); }
class MediaEntry {
  final String id, title, uri; final List<String> tags; final IconData icon;
  const MediaEntry(this.id,this.title,this.uri,this.tags,this.icon);
}
abstract class Catalog { Future<List<MediaEntry>> entries(); }
class DemoCatalog implements Catalog {
  @override Future<List<MediaEntry>> entries() async => const [
    MediaEntry('1','Big Buck Bunny','https://storage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',['animation','nature'],Icons.park),
    MediaEntry('2','Elephants Dream','https://storage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',['animation','science fiction'],Icons.auto_awesome),
    MediaEntry('3','Sintel','https://storage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',['animation','fantasy'],Icons.landscape),
    MediaEntry('4','Tears of Steel','https://storage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',['science fiction','film'],Icons.movie),
  ];
}
class MediaApp extends StatelessWidget {
  const MediaApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner:false,title:'MediaHub',theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:Colors.deepPurple,brightness:Brightness.dark),useMaterial3:true),home:const LibraryPage());
}
class LibraryPage extends StatefulWidget { const LibraryPage({super.key}); @override State<LibraryPage> createState()=>_LibraryPageState(); }
class _LibraryPageState extends State<LibraryPage> {
  List<MediaEntry> entries=[]; Set<String> favorites={}, history={}, tags={}; String query=''; int tab=0; bool loading=true; SharedPreferences? prefs;
  @override void initState(){super.initState();load();}
  Future<void> load() async { final p=await SharedPreferences.getInstance(); final data=await DemoCatalog().entries(); if(!mounted)return; setState((){prefs=p;entries=data;favorites=(p.getStringList('favorites')??[]).toSet();history=(p.getStringList('history')??[]).toSet();loading=false;}); }
  void favorite(MediaEntry e){setState((){if(!favorites.add(e.id))favorites.remove(e.id);});prefs?.setStringList('favorites',favorites.toList());}
  void play(MediaEntry e){setState(()=>history.add(e.id));prefs?.setStringList('history',history.toList());Navigator.push(context,MaterialPageRoute(builder:(_)=>PlayerPage(entry:e)));}
  @override Widget build(BuildContext context){ final allTags=entries.expand((e)=>e.tags).toSet().toList()..sort(); final filtered=entries.where((e)=>(tab==0|| (tab==1?favorites:history).contains(e.id))&&tags.every(e.tags.contains)&&(e.title+' '+e.tags.join(' ')).toLowerCase().contains(query.toLowerCase())).toList(); return Scaffold(appBar:AppBar(title:const Text('MediaHub'),actions:[IconButton(onPressed:()=>showAboutDialog(context:context,applicationName:'MediaHub',applicationVersion:'0.1.0',children:[const Text('Demo catalog of open films. Playback uses public sample URLs; no third-party catalog is queried.')]),icon:const Icon(Icons.info_outline))]),body:loading?const Center(child:CircularProgressIndicator()):Column(children:[Padding(padding:const EdgeInsets.all(12),child:TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search titles or tags',border:OutlineInputBorder()))),SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:allTags.map((tag)=>Padding(padding:const EdgeInsets.only(right:8),child:FilterChip(label:Text(tag),selected:tags.contains(tag),onSelected:(v)=>setState((){if(v){tags.add(tag);}else{tags.remove(tag);}})))).toList())),Expanded(child:filtered.isEmpty?const Center(child:Text('No matching media')):GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:0.9,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:filtered.length,itemBuilder:(context,i){final e=filtered[i];return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>play(e),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Container(width:double.infinity,color:Theme.of(context).colorScheme.secondaryContainer,child:Icon(e.icon,size:56))),Padding(padding:const EdgeInsets.fromLTRB(10,8,10,0),child:Text(e.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold))),Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(e.tags.join(' · '),maxLines:1,overflow:TextOverflow.ellipsis)),Align(alignment:Alignment.centerRight,child:IconButton(tooltip:'Favorite',onPressed:()=>favorite(e),icon:Icon(favorites.contains(e.id)?Icons.favorite:Icons.favorite_border)))])));}))]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view),label:'Explore'),NavigationDestination(icon:Icon(Icons.favorite_outline),label:'Favorites'),NavigationDestination(icon:Icon(Icons.history),label:'History')]));}
}
class PlayerPage extends StatefulWidget { final MediaEntry entry; const PlayerPage({super.key,required this.entry}); @override State<PlayerPage> createState()=>_PlayerPageState(); }
class _PlayerPageState extends State<PlayerPage>{ late final Player player; late final VideoController controller; String? error; @override void initState(){super.initState();player=Player();controller=VideoController(player);player.stream.error.listen((e){if(mounted)setState(()=>error=e);});player.open(Media(widget.entry.uri)).catchError((Object e){if(mounted)setState(()=>error=e.toString());});} @override void dispose(){player.dispose();super.dispose();} @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.entry.title)),body:Column(children:[AspectRatio(aspectRatio:16/9,child:Video(controller:controller)),if(error!=null)Padding(padding:const EdgeInsets.all(16),child:Text('Playback error: '+error!)),Padding(padding:const EdgeInsets.all(16),child:Text(widget.entry.tags.join(' · ')))]));}
}
