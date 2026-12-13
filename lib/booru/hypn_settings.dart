import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'quick_tags_download.dart';
import 'package:i_iwara/app/ui/widgets/glass/glass_surface.dart';
import 'package:i_iwara/app/ui/widgets/glass/liquid_glass_material.dart';
import 'site_settings.dart';

Widget hypnSettingsSurface(BuildContext context,Widget child,double radius){
  final scheme=Theme.of(context).colorScheme;
  if(scheme.brightness==Brightness.dark){
    return Material(color:scheme.surfaceContainer,borderRadius:BorderRadius.circular(radius),clipBehavior:Clip.antiAlias,child:DefaultTextStyle.merge(style:TextStyle(color:scheme.onSurface),child:child));
  }
  return GlassSurface(height:null,borderRadius:BorderRadius.circular(radius),liquidTouch:false,child:child);
}
final preferences=GetStorage();
final themeChoice=ValueNotifier<String>(preferences.read<String>('hypn.theme')??'system');
ThemeMode get hypnTheme=>themeChoice.value=='dark'?ThemeMode.dark:themeChoice.value=='light'?ThemeMode.light:ThemeMode.system;
class HypnSettings extends StatefulWidget{
  const HypnSettings({super.key});
  @override State<HypnSettings> createState()=>_HypnSettingsState();
}
class _HypnSettingsState extends State<HypnSettings>{
  Widget group(String title,List<Widget> children)=>Padding(padding:const EdgeInsets.fromLTRB(12,8,12,8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Padding(padding:const EdgeInsets.all(8),child:Text(title,style:Theme.of(context).textTheme.titleSmall)),hypnSettingsSurface(context,Column(children:children),20)]));
  Widget toggle(String name,String key,bool fallback)=>SwitchListTile(title:Text(name),value:preferences.read<bool>(key)??fallback,onChanged:(v)async{await preferences.write(key,v);if(mounted)setState((){});});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('设置')),body:ListView(children:[
    group('基础设置',[ListTile(leading:const Icon(Icons.language),title:const Text('网站与账号管理'),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const SiteSettings())))]),
    group('下载设置',[const DownloadLocationTile()]),
    group('个性化设置',[ListTile(title:const Text('主题'),trailing:DropdownButton<String>(value:themeChoice.value,items:const [DropdownMenuItem(value:'system',child:Text('跟随系统')),DropdownMenuItem(value:'light',child:Text('浅色')),DropdownMenuItem(value:'dark',child:Text('深色'))],onChanged:(v){if(v==null)return;themeChoice.value=v;preferences.write('hypn.theme',v);setState((){});})),SwitchListTile(title:const Text('液态玻璃'),value:glassMaterialMode.value==GlassMaterialMode.liquid,onChanged:(v){glassMaterialMode.value=v?GlassMaterialMode.liquid:GlassMaterialMode.material;preferences.write('hypn.glass',v);setState((){});}),ListTile(title:const Text('网格列数'),trailing:DropdownButton<int>(value:preferences.read<int>('hypn.columns')??2,items:[for(final n in [2,3,4])DropdownMenuItem(value:n,child:Text('$n'))],onChanged:(v){if(v!=null){preferences.write('hypn.columns',v);setState((){});}}))]),
    group('播放器设置',[toggle('自动播放','hypn.autoplay',true),toggle('断点续播','hypn.resume',true),toggle('进度条画面预览','hypn.preview',true),toggle('亮度与音量手势','hypn.gestures',true),ListTile(title:const Text('默认播放速度'),trailing:DropdownButton<double>(value:preferences.read<double>('hypn.rate')??1.0,items:[for(final v in <double>[.5,1,1.25,1.5,2])DropdownMenuItem(value:v,child:Text('${v}x'))],onChanged:(v){if(v!=null){preferences.write('hypn.rate',v);setState((){});}}))]),
    group('其他',[const ListTile(title:Text('关于 Hypn Client'),subtitle:Text('v0.4.3 · Android · 基于 LoveIwara（MIT）')),ListTile(title:const Text('清空当前网站浏览历史'),onTap:()async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('清空浏览历史？'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('取消')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('清空'))]));if(ok==true)await preferences.remove(currentSite().key('history'));})])
  ]));
}
class HypnMe extends StatelessWidget{
  final VoidCallback favorites,history;
  const HypnMe({super.key,required this.favorites,required this.history});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('我的')),body:ListView(padding:const EdgeInsets.all(16),children:[
    hypnSettingsSurface(context,Padding(padding:const EdgeInsets.all(18),child:Column(children:[const CircleAvatar(radius:32,child:Icon(Icons.person,size:36)),const SizedBox(height:10),const Text('本地个人中心'),Text(currentSite().name),const Text('网站认证请在网站管理中配置')])),24),
    const SizedBox(height:12),ListTile(leading:const Icon(Icons.favorite_outline),title:const Text('我的收藏'),onTap:(){Navigator.pop(context);favorites();}),ListTile(leading:const Icon(Icons.history),title:const Text('浏览历史'),onTap:(){Navigator.pop(context);history();}),ListTile(leading:const Icon(Icons.download),title:const Text('下载管理'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const HypnDownloads()))),ListTile(leading:const Icon(Icons.settings),title:const Text('设置'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const HypnSettings())))
  ]));
}
class HypnDownloads extends StatefulWidget{
  const HypnDownloads({super.key});
  @override State<HypnDownloads> createState()=>_HypnDownloadsState();
}
class _HypnDownloadsState extends State<HypnDownloads>{
  Future<List<FileSystemEntity>> files()async{final folder=await downloadFolder();if(!await folder.exists())return [];return folder.list().where((f)=>f is File&&!f.path.endsWith('.part')).toList();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('下载管理')),body:FutureBuilder<List<FileSystemEntity>>(future:files(),builder:(context,s){if(s.hasError)return const Center(child:Text('无法读取下载目录'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final rows=s.data!;if(rows.isEmpty)return const Center(child:Text('暂无下载'));return ListView.builder(itemCount:rows.length,itemBuilder:(context,i){final f=rows[i];return ListTile(leading:const Icon(Icons.insert_drive_file),title:Text(f.uri.pathSegments.last),subtitle:Text(f.path),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('删除本地文件？'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('取消')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('删除'))]));if(yes==true){await f.delete();if(mounted)setState((){});}}));});}));
}
