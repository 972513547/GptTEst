import 'dart:async';
import 'package:i_iwara/app/ui/widgets/glass/glass_surface.dart';
import 'package:i_iwara/app/ui/widgets/glass/liquid_glass_material.dart';
import 'package:i_iwara/app/ui/pages/video_detail/widgets/player/seek_preview.dart';
import 'package:i_iwara/app/ui/pages/video_detail/widgets/player/player_box_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:get_storage/get_storage.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:i_iwara/app/ui/widgets/aspect_corrected_video.dart';
import 'package:i_iwara/app/ui/pages/video_detail/widgets/player/player_icon.dart';
import 'package:i_iwara/app/ui/pages/video_detail/widgets/player/toolbar_fade_visibility.dart';

/// Booru bridge: original LoveIwara icons, video surface and toolbar visibility.
/// The Iwara-specific state controller is not instantiated.
class BooruPlayer extends StatefulWidget {
  final VideoController controller;
  final String title;
  final String resumeKey;
  final String mediaUrl;
  final Map<String,String> headers;
  final bool fullscreen;
  const BooruPlayer({super.key,required this.controller,required this.title,required this.resumeKey,required this.mediaUrl,required this.headers,this.fullscreen=false});
  @override State<BooruPlayer> createState()=>_BooruPlayerState();
}
class _BooruPlayerState extends State<BooruPlayer> with SingleTickerProviderStateMixin {
  late final AnimationController bars;
  Timer? hideTimer;
  bool locked=false, holding=false;
  double oldRate=1, previousVolume=100, brightness=.5;
  bool adjustBrightness=false;
  Timer? hudTimer;
  PlayerSymbol hudSymbol=PlayerSymbol.volumeHigh;
  String? hudText;
  StreamSubscription<Duration>? progressSub;
  int lastSavedSecond=-1;
  final store=GetStorage();
  double? seekValue;
  Player? previewPlayer;
  VideoController? previewController;
  Timer? previewTimer;
  bool previewReady=false,previewFailed=false,previewBusy=false;
  double? pendingPreview;
  Future<void> preparePreview() async {
    if(previewPlayer!=null||previewFailed)return;
    final pp=Player();
    previewPlayer=pp;
    try {
      previewController=VideoController(pp);
      await pp.setVolume(0);
      if(!mounted)return;
      await pp.open(Media(widget.mediaUrl,httpHeaders:widget.headers),play:false);
      if(!mounted)return;
      setState(()=>previewReady=true);
      if(seekValue!=null)queuePreview(seekValue!);
    } catch (_) {if(mounted)setState(()=>previewFailed=true);}
  }
  void queuePreview(double value){
    if(!(store.read<bool>('hypn.preview')??true))return;
    pendingPreview=value;
    if(previewPlayer==null&&!previewFailed)unawaited(preparePreview());
    if(!previewReady||previewFailed||previewBusy||previewTimer?.isActive==true)return;
    previewTimer=Timer(const Duration(milliseconds:180),()async{
      final target=pendingPreview;
      pendingPreview=null;
      if(!mounted||seekValue==null||target==null)return;
      previewBusy=true;
      try{await previewPlayer!.seek(Duration(milliseconds:target.round()));}
      catch(_){if(mounted)setState(()=>previewFailed=true);}
      finally{previewBusy=false;if(mounted&&!previewFailed&&pendingPreview!=null&&seekValue!=null)queuePreview(pendingPreview!);}
    });
  }
  void updateSeek(double value){setState(()=>seekValue=value);queuePreview(value);}
  Widget glassPanel(Widget child)=>Builder(builder:(context){final scheme=Theme.of(context).colorScheme;if(scheme.brightness==Brightness.dark)return Material(color:scheme.surfaceContainerHigh,borderRadius:BorderRadius.circular(24),clipBehavior:Clip.antiAlias,child:Padding(padding:const EdgeInsets.all(12),child:child));return LiquidGlassScope(backend:glassMaterialMode.value==GlassMaterialMode.liquid?GlassBackend.liquidWidgets:GlassBackend.material,child:GlassMenuPanel(child:GlassSurface(height:null,borderRadius:BorderRadius.circular(24),liquidTouch:false,padding:const EdgeInsets.all(12),child:child)));});
  Widget previewWidget()=>Positioned(left:12,right:12,bottom:65,child:LayoutBuilder(builder:(context,c){
    final max=player.state.duration.inMilliseconds;
    final x=max>0?(seekValue!/max).clamp(0.0,1.0)*c.maxWidth:0.0;
    final w=player.state.width??0;
    final h=player.state.height??0;
    return SizedBox(height:1,child:Stack(clipBehavior:Clip.none,children:[
      Positioned(left:x,bottom:0,child:SeekPreview(time:Duration(milliseconds:seekValue!.round()),videoAspectRatio:w>0&&h>0?w/h:16/9,anchorX:x,trackWidth:c.maxWidth,visible:true,showFrame:previewReady&&!previewFailed,previewController:previewController))
    ]));
  }));
  Player get player=>widget.controller.player;
  @override void initState(){super.initState();bars=AnimationController(vsync:this,duration:const Duration(milliseconds:220),value:1);scheduleHide();if(!widget.fullscreen){progressSub=player.stream.position.listen((v){if(v.inSeconds~/5==lastSavedSecond)return;lastSavedSecond=v.inSeconds~/5;if(v.inSeconds>2)unawaited(store.write(widget.resumeKey,v.inMilliseconds));});}unawaited(readBrightness());}
  Future<void> readBrightness()async{try{brightness=await ScreenBrightness.instance.application;}catch(_){} }
  void showHud(PlayerSymbol symbol,String text){hudTimer?.cancel();if(!mounted)return;setState((){hudSymbol=symbol;hudText=text;});hudTimer=Timer(const Duration(milliseconds:900),(){if(mounted)setState(()=>hudText=null);});}
  void changeVertical(double delta){if(adjustBrightness){brightness=(brightness+delta).clamp(0.0,1.0).toDouble();unawaited(ScreenBrightness.instance.setApplicationScreenBrightness(brightness).catchError((Object _){}));showHud(brightnessSymbolFor(brightness),'${(brightness*100).round()}%');}else{final v=(player.state.volume+delta*100).clamp(0.0,100.0).toDouble();unawaited(player.setVolume(v));showHud(volumeSymbolFor(v/100),'${v.round()}%');}}
  void scheduleHide(){hideTimer?.cancel();hideTimer=Timer(const Duration(seconds:4),(){if(mounted&&!locked)bars.reverse();});}
  void showBars(){bars.forward();scheduleHide();}
  void toggleBars(){if(bars.value>0.5){hideTimer?.cancel();bars.reverse();}else{showBars();}}
  @override void dispose(){hideTimer?.cancel();hudTimer?.cancel();previewTimer?.cancel();previewPlayer?.dispose();progressSub?.cancel();if(!widget.fullscreen){final pos=player.state.position;final end=player.state.duration;if(end.inSeconds>0&&end-pos< const Duration(seconds:3)){unawaited(store.remove(widget.resumeKey));}else if(pos.inSeconds>2){unawaited(store.write(widget.resumeKey,pos.inMilliseconds));}unawaited(ScreenBrightness.instance.resetApplicationScreenBrightness().catchError((Object _){}));}bars.dispose();if(holding)unawaited(player.setRate(oldRate));super.dispose();}
  String time(Duration d){final h=d.inHours;final m=d.inMinutes.remainder(60).toString().padLeft(2,'0');final s=d.inSeconds.remainder(60).toString().padLeft(2,'0');return h>0?'$h:$m:$s':'$m:$s';}
  Future<void> seekBy(int seconds)async{final end=player.state.duration.inMilliseconds;final target=(player.state.position.inMilliseconds+seconds*1000).clamp(0,end).toInt();await player.seek(Duration(milliseconds:target));}
  bool openingFullscreen=false;
  Future<void> full()async{
    if(widget.fullscreen){Navigator.pop(context);return;}
    if(openingFullscreen)return;
    openingFullscreen=true;
    hideTimer?.cancel();
    try{
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft]);
      try{await const MethodChannel('i_iwara/orientation').invokeMethod<void>('setOrientation','landscape_left');}on MissingPluginException{}
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if(!mounted)return;
      await Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(backgroundColor:Colors.black,body:Center(child:BooruPlayer(controller:widget.controller,title:widget.title,resumeKey:widget.resumeKey,mediaUrl:widget.mediaUrl,headers:widget.headers,fullscreen:true)))));
    }finally{try{await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);try{await const MethodChannel('i_iwara/orientation').invokeMethod<void>('setOrientation','portrait');}on MissingPluginException{}await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);}finally{openingFullscreen=false;if(mounted)showBars();}}
  }
  Widget button(PlayerSymbol symbol,String tooltip,VoidCallback tap)=>IconButton(tooltip:tooltip,onPressed:tap,visualDensity:VisualDensity.compact,icon:PlayerIcon(symbol,size:widget.fullscreen?20:18,color:Colors.white));
  Future<void> settings()async{
    hideTimer?.cancel();
    await showModalBottomSheet<void>(context:context,backgroundColor:Colors.transparent,builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:glassPanel(Column(mainAxisSize:MainAxisSize.min,children:[
      const ListTile(title:Text('播放速度')),
      Wrap(alignment:WrapAlignment.center,spacing:8,children:[for(final rate in <double>[.25,.5,.75,1,1.25,1.5,1.75,2,2.5,3])ChoiceChip(label:Text('${rate}x'),selected:player.state.rate==rate,onSelected:(_){player.setRate(rate);Navigator.pop(ctx);})]),
      ListTile(leading:const PlayerIcon(PlayerSymbol.volumeHigh),title:const Text('音量'),subtitle:StreamBuilder<double>(stream:player.stream.volume,initialData:player.state.volume,builder:(_,s)=>Slider(value:(s.data??100).clamp(0,100).toDouble(),max:100,onChanged:player.setVolume))),
    ])))));
    if(mounted)showBars();
  }
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box)=>PlayerBoxScope(size:Size(box.maxWidth,box.maxHeight),child:ColoredBox(color:Colors.black,child:Stack(fit:StackFit.expand,children:[
    AspectCorrectedVideo(controller:widget.controller,controls:null),
    LayoutBuilder(builder:(context,c)=>GestureDetector(behavior:HitTestBehavior.opaque,onTap:toggleBars,onDoubleTapDown:locked?null:(d){final x=d.localPosition.dx/c.maxWidth;if(x<.33){unawaited(seekBy(-10));}else if(x>.67){unawaited(seekBy(10));}else{unawaited(player.playOrPause());}showBars();},onDoubleTap:locked?null:(){},onVerticalDragStart:(locked||!(store.read<bool>('hypn.gestures')??true))?null:(d){adjustBrightness=d.localPosition.dx<c.maxWidth/2;hideTimer?.cancel();},onVerticalDragUpdate:(locked||!(store.read<bool>('hypn.gestures')??true))?null:(d){changeVertical(-d.delta.dy/c.maxHeight);},onVerticalDragEnd:locked?null:(_){showBars();},onVerticalDragCancel:(){showBars();},onLongPressStart:locked?null:(_){oldRate=player.state.rate;holding=true;player.setRate(2);setState((){});},onLongPressEnd:locked?null:(_){player.setRate(oldRate);setState(()=>holding=false);},onHorizontalDragStart:locked?null:(_){hideTimer?.cancel();updateSeek(player.state.position.inMilliseconds.toDouble());},onHorizontalDragUpdate:locked?null:(d){updateSeek(((seekValue??0)+d.delta.dx/c.maxWidth*90000).clamp(0,player.state.duration.inMilliseconds.toDouble()).toDouble());},onHorizontalDragEnd:locked?null:(_){if(seekValue!=null)player.seek(Duration(milliseconds:seekValue!.round()));setState(()=>seekValue=null);showBars();},onHorizontalDragCancel:(){setState(()=>seekValue=null);showBars();})),
    if(hudText!=null)Center(child:DecoratedBox(decoration:BoxDecoration(color:Colors.black54,borderRadius:BorderRadius.circular(12)),child:Padding(padding:const EdgeInsets.all(12),child:PlayerHudMessage(symbol:hudSymbol,text:hudText!)))),
    if(holding)const Align(alignment:Alignment.topCenter,child:Padding(padding:EdgeInsets.all(12),child:PlayerHudMessage(symbol:PlayerSymbol.speed,text:'2x'))),
    if(seekValue!=null)previewWidget(),
    Align(alignment:Alignment.topCenter,child:ToolbarFadeVisibility(animation:bars,child:DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.black87,Colors.transparent])),child:SafeArea(bottom:false,child:Row(children:[
      if(widget.fullscreen)button(PlayerSymbol.back,'返回',()=>Navigator.pop(context)),
      Expanded(child:Text(widget.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:13))),
      button(locked?PlayerSymbol.lock:PlayerSymbol.lockOpen,'锁定',(){setState(()=>locked=!locked);showBars();}),
      if(!locked)button(PlayerSymbol.more,'播放器设置',settings),
    ]))))),
    if(!locked)Align(alignment:Alignment.bottomCenter,child:ToolbarFadeVisibility(animation:bars,child:DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.bottomCenter,end:Alignment.topCenter,colors:[Colors.black87,Colors.transparent])),child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),child:StreamBuilder<Duration>(stream:player.stream.position,initialData:player.state.position,builder:(context,s){
      final total=player.state.duration;final max=total.inMilliseconds>0?total.inMilliseconds.toDouble():1.0;final position=seekValue??(s.data??Duration.zero).inMilliseconds.toDouble();
      return Column(mainAxisSize:MainAxisSize.min,children:[
        SizedBox(height:20,child:SliderTheme(data:SliderTheme.of(context).copyWith(trackHeight:4,thumbShape:const RoundSliderThumbShape(enabledThumbRadius:6),overlayShape:const RoundSliderOverlayShape(overlayRadius:10),inactiveTrackColor:Colors.white30),child:Slider(value:position.clamp(0,max).toDouble(),max:max,onChangeStart:(v){hideTimer?.cancel();updateSeek(v);},onChanged:updateSeek,onChangeEnd:(v){player.seek(Duration(milliseconds:v.round()));setState(()=>seekValue=null);showBars();}))),
        Row(children:[
          StreamBuilder<bool>(stream:player.stream.playing,initialData:player.state.playing,builder:(_,v)=>button(v.data==true?PlayerSymbol.pause:PlayerSymbol.play,'播放 / 暂停',(){player.playOrPause();showBars();})),
          Expanded(child:Text('${time(Duration(milliseconds:position.round()))} / ${time(total)}',maxLines:1,style:const TextStyle(color:Colors.white,fontSize:11))),
          StreamBuilder<double>(stream:player.stream.volume,initialData:player.state.volume,builder:(_,v)=>button(volumeSymbolFor((v.data??100)/100),'静音',(){if((v.data??100)>0){previousVolume=v.data??100;player.setVolume(0);}else{player.setVolume(previousVolume);}showBars();})),
          TextButton(onPressed:settings,child:const Text('倍速',style:TextStyle(color:Colors.white,fontSize:11))),
          button(widget.fullscreen?PlayerSymbol.exitFullscreen:PlayerSymbol.fullscreen,'全屏',full),
        ]),
      ]);
    }))))),
  ]))));
}
