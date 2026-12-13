import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

const downloadPathKey='hypn.download.path';
Future<Directory> downloadFolder() async {
  final custom=GetStorage().read<String>(downloadPathKey);
  final root=await getExternalStorageDirectory()??await getApplicationDocumentsDirectory();
  return Directory(custom==null||custom.isEmpty?'${root.path}/Downloads':custom);
}
Future<void> verifyDownloadFolder(Directory folder) async {
  await folder.create(recursive:true);
  final probe=File('${folder.path}/.hypn-write-${DateTime.now().microsecondsSinceEpoch}');
  try {await probe.writeAsString('test',flush:true);} finally {if(await probe.exists())await probe.delete();}
}
class DownloadLocationTile extends StatefulWidget{
  const DownloadLocationTile({super.key});
  @override State<DownloadLocationTile> createState()=>_DownloadLocationTileState();
}
class _DownloadLocationTileState extends State<DownloadLocationTile>{
  final store=GetStorage();
  Future<void> change()async{
    final current=await downloadFolder();
    if(!mounted)return;
    final controller=TextEditingController(text:current.path);
    final value=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('下载保存位置'),content:TextField(controller:controller,decoration:const InputDecoration(labelText:'文件夹绝对路径',hintText:'/storage/emulated/0/Download/Hypn'),autocorrect:false),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('取消')),TextButton(onPressed:()=>Navigator.pop(c,''),child:const Text('恢复默认')),FilledButton(onPressed:()=>Navigator.pop(c,controller.text.trim()),child:const Text('保存'))]));
    controller.dispose();
    if(value==null||!mounted)return;
    try{
      if(value.isEmpty){await store.remove(downloadPathKey);}
      else {
        if(!value.startsWith('/')||value.split('/').contains('..'))throw const FormatException('请输入有效的绝对路径');
        final target=Directory(value);
        try{await verifyDownloadFolder(target);}on FileSystemException{
          if(!Platform.isAndroid)rethrow;
          if(!mounted)return;
          final grant=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('需要存储访问权限'),content:const Text('此文件夹无法直接写入。可以授权所有文件访问，或者选择应用专属目录。'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('取消')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('前往授权'))]));
          if(grant!=true)return;
          if(!await Permission.manageExternalStorage.request().isGranted)throw const FileSystemException('未获得文件夹访问权限');
          await verifyDownloadFolder(target);
        }
        await store.write(downloadPathKey,value);
      }
      if(mounted){setState((){});ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('已更新下载目录；原有文件不自动移动')));}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('无法使用此目录：$e')));}
  }
  @override Widget build(BuildContext context)=>FutureBuilder<Directory>(future:downloadFolder(),builder:(context,s)=>ListTile(leading:const Icon(Icons.folder_open),title:const Text('下载保存位置'),subtitle:Text(s.data?.path??'读取中'),trailing:const Icon(Icons.chevron_right),onTap:change));
}
class QuickSearchTags extends StatefulWidget{
  final String siteId;
  final String currentQuery;
  final ValueChanged<String> onSearch;
  const QuickSearchTags({super.key,required this.siteId,required this.currentQuery,required this.onSearch});
  @override State<QuickSearchTags> createState()=>_QuickSearchTagsState();
}
class _QuickSearchTagsState extends State<QuickSearchTags>{
  final store=GetStorage();
  String get storageKey=>'site.${widget.siteId}.quickTags';
  List<String> get tags=>(store.read<List>(storageKey)??['video']).whereType<String>().toList();
  Future<void> add()async{
    final controller=TextEditingController();
    final v=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('添加快捷标签'),content:TextField(controller:controller,autofocus:true,decoration:const InputDecoration(hintText:'video 或其他搜索标签'),onSubmitted:(x)=>Navigator.pop(c,x)),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('取消')),FilledButton(onPressed:()=>Navigator.pop(c,controller.text),child:const Text('添加'))]));
    controller.dispose();
    if(!mounted||v==null)return;
    final tag=v.trim();
    if(tag.isEmpty)return;
    final list=tags;
    if(list.contains(tag))return;
    list.add(tag);
    await store.write(storageKey,list);
    if(mounted)setState((){});
  }
  Future<void> remove(String tag)async{
    final list=tags..remove(tag);
    await store.write(storageKey,list);
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:Align(alignment:Alignment.centerLeft,child:Wrap(spacing:6,runSpacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[for(final tag in tags)InputChip(label:Text(tag),selected:widget.currentQuery==tag,onPressed:()=>widget.onSearch(tag),onDeleted:()=>remove(tag)),ActionChip(avatar:const Icon(Icons.add,size:18),label:const Text('快捷标签'),onPressed:add)])));
}
