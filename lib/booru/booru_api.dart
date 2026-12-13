import 'dart:convert';
import 'dart:io';
import 'package:xml/xml.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BooruSite {
  final String id, name, endpoint, engine, format;
  const BooruSite({required this.id,required this.name,required this.endpoint,required this.engine,this.format='auto'});
  static const initial=BooruSite(id:'sakuga',name:'Sakugabooru',endpoint:'https://www.sakugabooru.com/post.json',engine:'moebooru');
  factory BooruSite.fromJson(Map m)=>BooruSite(id:m['id'] as String,name:m['name'] as String,endpoint:m['endpoint'] as String,engine:m['engine'] as String,format:m['format'] as String? ?? 'auto');
  Map<String,String> toJson()=>{'id':id,'name':name,'endpoint':endpoint,'engine':engine,'format':format};
  Uri get uri {
    final u=Uri.parse(endpoint);
    if(u.scheme!='https'||u.host.isEmpty||u.userInfo.isNotEmpty||u.hasFragment)throw const FormatException('请输入有效 HTTPS API 地址');
    if(u.queryParameters.keys.any((k)=>['api_key','user_id','token','password'].contains(k.toLowerCase())))throw const FormatException('认证信息必须单独填写');
    return u;
  }
  String get origin=>uri.origin;
  Map<String,String> get headers=>{'User-Agent':'SakugaClient/0.2 (Android)','Referer':origin};
  String key(String kind)=>'site.$id.$kind';
  Uri request(String tags,int page,{String? apiKey,String? userId}){
    final u=uri;
    return u.replace(queryParameters:{...u.queryParameters,
      if(engine=='gelbooru') ...{'page':'dapi','s':'post','q':'index','pid':'${page-1}',if(format!='xml')'json':'1'}
      else 'page':'$page',
      'limit':'$booruPageSize','tags':tags,
      if(engine=='gelbooru'&&apiKey!=null&&apiKey.isNotEmpty)'api_key':apiKey,
      if(engine=='gelbooru'&&userId!=null&&userId.isNotEmpty)'user_id':userId,
    });
  }
}
const booruPageSize=24;
class BooruPage {
  final List<Post> posts;
  final int? total;
  final int rawCount;
  const BooruPage(this.posts,this.total,this.rawCount);
}
int? parseBooruCount(dynamic value){
  final n=int.tryParse('$value');
  return n!=null&&n>=0?n:null;
}
class Post {
  final BooruSite site;
  final Map<String,dynamic> data;
  Post(this.site,this.data);
  String get id=>'${data['id']}';
  String get tags=>'${data['tags']??''}';
  String url(String key){
    final v=data[key]?.toString()??'';
    if(v.isEmpty)return '';
    final u=Uri.tryParse(site.uri.resolve(v).toString());
    return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty?u.toString():'';
  }
  String get file=>url('file_url');
  String get preview=>url('preview_url').isNotEmpty?url('preview_url'):url('sample_url');
  bool get video=>RegExp(r'\.(mp4|webm|m4v|mov|mkv)$',caseSensitive:false).hasMatch(Uri.tryParse(file)?.path??'');
}
BooruPage parseBooruPage(BooruSite site,String body){
  final text=body.trim().replaceFirst('\uFEFF','').trim();
  late List rows;
  int? total;
  if(text.startsWith('<')){
    if(RegExp(r'<!\s*(DOCTYPE|ENTITY)',caseSensitive:false).hasMatch(text))throw const FormatException('不支持 DTD / ENTITY');
    final root=XmlDocument.parse(text).rootElement;
    if(root.name.local!='posts')throw const FormatException('不是 DAPI XML 作品列表');
    total=parseBooruCount(root.getAttribute('count'));
    rows=root.findElements('post').map((p)=>{for(final a in p.attributes)a.name.local:a.value}).toList();
  }else{
    final decoded=jsonDecode(text);
    if(decoded is List){rows=decoded;}
    else if(decoded is Map){
      final attributes=decoded['@attributes'];
      total=parseBooruCount(attributes is Map?attributes['count']:decoded['count']??decoded['total']);
      final value=decoded['post']??decoded['posts'];
      if(total==null&&value is Map){final attrs=value['@attributes'];total=parseBooruCount(attrs is Map?attrs['count']:value['count']);}
      if(value is List){rows=value;}
      else if(value is Map&&value['post'] is List){rows=value['post'] as List;}
      else if(value is Map&&value.containsKey('id')){rows=[value];}
      else if(decoded['@attributes'] is Map&&'${decoded['@attributes']['count']}'=='0'){rows=[];}
      else{throw const FormatException('未识别的 JSON 作品列表');}
    }else{throw const FormatException('未识别的 API 响应');}
  }
  final result=rows.whereType<Map>().where((r)=>RegExp(r'^\d+$').hasMatch('${r['id']}')).map((r)=>Post(site,Map<String,dynamic>.from(r))).where((p)=>p.file.isNotEmpty).toList();
  if(rows.isNotEmpty&&result.isEmpty)throw const FormatException('响应缺少兼容的 HTTPS 媒体地址或 ID');
  return BooruPage(result,total,rows.length);
}
List<Post> parsePosts(BooruSite site,String body)=>parseBooruPage(site,body).posts;
Future<List<Post>> fetchPosts(BooruSite site,String tags,int page) async=>(await fetchBooruPage(site,tags,page)).posts;
Future<BooruPage> fetchBooruPage(BooruSite site,String tags,int page) async{
  const vault=FlutterSecureStorage();
  final key=site.engine=='gelbooru'?await vault.read(key:site.key('apiKey')):null;
  final user=site.engine=='gelbooru'?await vault.read(key:site.key('userId')):null;
  final client=HttpClient()..connectionTimeout=const Duration(seconds:15);
  try{
    final req=await client.getUrl(site.request(tags,page,apiKey:key,userId:user));
    req.followRedirects=false;
    site.headers.forEach(req.headers.set);
    final response=await req.close().timeout(const Duration(seconds:25));
    if(response.statusCode!=200)throw HttpException('HTTP ${response.statusCode}：请检查 API 地址、权限或 CDN 限制');
    final buffer=StringBuffer();
    int length=0;
    await for(final chunk in response.transform(utf8.decoder).timeout(const Duration(seconds:25))){
      length+=chunk.length;
      if(length>4000000)throw const FormatException('API 响应过大');
      buffer.write(chunk);
    }
    return parseBooruPage(site,buffer.toString());
  }on FormatException{throw const FormatException('无法解析 API 响应，请检查站点类型、接口路径或媒体字段');}
  on SocketException{throw const HttpException('无法连接网站');}
  finally{client.close(force:true);}
}

 
/// Fetch count metadata without downloading every page. Never follow redirects
/// or send credentials to a different origin. Unsupported endpoints stay unknown.
Future<int?> fetchBooruTotal(BooruSite site,String tags) async {
  final client=HttpClient()..connectionTimeout=const Duration(seconds:8);
  try {
    Uri uri;
    if(site.engine=='gelbooru'){
      const vault=FlutterSecureStorage();
      final key=await vault.read(key:site.key('apiKey'));
      final user=await vault.read(key:site.key('userId'));
      final original=site.request(tags,1,apiKey:key,userId:user);
      final params=Map<String,String>.of(original.queryParameters)..remove('json');
      params['limit']='1';
      uri=original.replace(queryParameters:params);
    }else if(site.engine=='moebooru'){
      final original=site.uri;
      final path=original.path;
      if(!path.endsWith('/post.json'))return null;
      uri=original.replace(path:path.substring(0,path.length-'post.json'.length)+'post.xml',queryParameters:{...original.queryParameters,'tags':tags,'page':'1','limit':'1'});
    }else{return null;}
    final request=await client.getUrl(uri);
    request.followRedirects=false;
    site.headers.forEach(request.headers.set);
    final response=await request.close().timeout(const Duration(seconds:12));
    if(response.statusCode!=200)return null;
    final buffer=StringBuffer();
    await for(final chunk in response.transform(utf8.decoder).timeout(const Duration(seconds:12))){
      buffer.write(chunk);
      if(buffer.length>1000000)return null;
    }
    final body=buffer.toString().trim();
    if(body.startsWith('<')){
      if(RegExp(r'<!\s*(DOCTYPE|ENTITY)',caseSensitive:false).hasMatch(body))return null;
      final root=XmlDocument.parse(body).rootElement;
      if(root.name.local!='posts')return null;
      return parseBooruCount(root.getAttribute('count'));
    }
    final decoded=jsonDecode(body);
    if(decoded is Map){
      final attr=decoded['@attributes'];
      return parseBooruCount(attr is Map?attr['count']:decoded['count']??decoded['total']);
    }
    return null;
  }catch(_){return null;}
  finally{client.close(force:true);}
}
