import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'booru_api.dart';

List<BooruSite> readSites(){
  final rows=GetStorage().read<List>('booru.sites')??[];
  return [BooruSite.initial,...rows.whereType<Map>().map(BooruSite.fromJson)];
}
BooruSite currentSite(){
  final id=GetStorage().read<String>('booru.active');
  return readSites().firstWhere((s)=>s.id==id,orElse:()=>BooruSite.initial);
}
class SiteSettings extends StatefulWidget{
  const SiteSettings({super.key});
  @override State<SiteSettings> createState()=>_SiteSettingsState();
}
class _SiteSettingsState extends State<SiteSettings>{
  final store=GetStorage();
  final vault=const FlutterSecureStorage();
  bool busy=false;
  Future<void> edit([BooruSite? previous])async{
    final name=TextEditingController(text:previous?.name??'');
    final endpoint=TextEditingController(text:previous?.endpoint??'https://');
    final user=TextEditingController(text:previous==null?'':await vault.read(key:previous.key('userId'))??'');
    final key=TextEditingController(text:previous==null?'':await vault.read(key:previous.key('apiKey'))??'');
    var engine=previous?.engine??'gelbooru',format=previous?.format??'auto';
    if(!mounted){for(final c in [name,endpoint,user,key]){c.dispose();}return;}
    final candidate=await showDialog<BooruSite>(context:context,builder:(context)=>StatefulBuilder(builder:(context,refresh)=>AlertDialog(title:Text(previous==null?'添加网站':'编辑网站'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:const InputDecoration(labelText:'名称')),
      TextField(controller:endpoint,decoration:const InputDecoration(labelText:'HTTPS API 完整地址',hintText:'https://example.com/index.php')),
      DropdownButtonFormField<String>(initialValue:engine,items:const [DropdownMenuItem(value:'gelbooru',child:Text('Gelbooru DAPI')),DropdownMenuItem(value:'moebooru',child:Text('Moebooru'))],onChanged:(v)=>refresh(()=>engine=v!)),
      DropdownButtonFormField<String>(initialValue:format,items:const [DropdownMenuItem(value:'auto',child:Text('自动识别')),DropdownMenuItem(value:'json',child:Text('JSON')),DropdownMenuItem(value:'xml',child:Text('XML'))],onChanged:(v)=>refresh(()=>format=v!)),
      if(engine=='gelbooru')...[
      TextField(controller:user,decoration:const InputDecoration(labelText:'User ID（可选）')),
      TextField(controller:key,obscureText:true,decoration:const InputDecoration(labelText:'API Key（可选）')),
      ]
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('取消')),FilledButton(onPressed:(){
      try{
        final s=BooruSite(id:previous?.id??DateTime.now().microsecondsSinceEpoch.toString(),name:name.text.trim(),endpoint:endpoint.text.trim(),engine:engine,format:format);
        if(s.name.isEmpty)throw const FormatException('请填写名称');
        s.uri;
        Navigator.pop(context,s);
      }catch(e){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('请填写名称及有效 HTTPS API 地址')));}
    },child:const Text('保存'))])));
    try{
      if(candidate!=null){
        final rows=readSites().where((s)=>s.id!='sakuga'&&s.id!=candidate.id).toList()..add(candidate);
        await vault.write(key:candidate.key('apiKey'),value:candidate.engine=='gelbooru'?key.text.trim():'');
        await vault.write(key:candidate.key('userId'),value:candidate.engine=='gelbooru'?user.text.trim():'');
        await store.write('booru.sites',rows.map((s)=>s.toJson()).toList());
        if(mounted)setState((){});
      }
    }finally{for(final c in [name,endpoint,user,key]){c.dispose();}}
  }
  Future<void> test(BooruSite site)async{
    setState(()=>busy=true);
    String result;
    try{final rows=await fetchPosts(site,'',1);result='连接成功，读取 ${rows.length} 条作品';}
    catch(e){result=e.toString();}
    if(mounted){setState(()=>busy=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(result)));}
  }
  Future<void> remove(BooruSite site)async{
    await store.write('booru.sites',readSites().where((s)=>s.id!='sakuga'&&s.id!=site.id).map((s)=>s.toJson()).toList());
    await vault.delete(key:site.key('apiKey'));await vault.delete(key:site.key('userId'));
    if(currentSite().id==site.id||store.read<String>('booru.active')==site.id)await store.write('booru.active','sakuga');
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('网站管理'),actions:[IconButton(onPressed:busy?null:()=>edit(),icon:const Icon(Icons.add))]),body:ListView(padding:const EdgeInsets.all(12),children:[
    if(busy)const LinearProgressIndicator(),
    for(final site in readSites())Card(child:Column(children:[
      ListTile(leading:Icon(currentSite().id==site.id?Icons.radio_button_checked:Icons.radio_button_off),title:Text(site.name),subtitle:Text('${site.engine} · ${site.endpoint}'),onTap:busy?null:()async{await store.write('booru.active',site.id);if(mounted)Navigator.pop(context,true);}),
      ButtonBar(children:[TextButton(onPressed:busy?null:()=>test(site),child:const Text('连接测试')),if(site.id!='sakuga')...[
        TextButton(onPressed:busy?null:()=>edit(site),child:const Text('编辑')),
        TextButton(onPressed:busy?null:()=>remove(site),child:const Text('删除')),
      ]])
    ])),
    const Padding(padding:EdgeInsets.all(12),child:Text('支持 Gelbooru DAPI 与 Moebooru JSON。请提供完整 HTTPS API 地址。认证信息仅用于对应站点 API。'))
  ]));
}
