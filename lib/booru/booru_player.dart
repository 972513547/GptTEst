import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final bool fullscreen;
  const BooruPlayer({super.key,required this.controller,required this.title,this.fullscreen=false});
  @override State<BooruPlayer> createState()=>_BooruPlayerState();
}
class _BooruPlayerState extends State<BooruPlayer> with SingleTickerProviderStateMixin {
  late final AnimationController bars;
  Timer? hideTimer;
  bool locked=false, holding=false;
  double oldRate=1;
  double? seekValue;
  Player get player=>widget.controller.player;
  @override void initState(){super.initState();bars=AnimationController(vsync:this,duration:const Duration(milliseconds:220),value:1);scheduleHide();}
  void scheduleHide(){hideTimer?.cancel();hideTimer=Timer(const Duration(seconds:4),(){if(mounted&&!locked)bars.reverse();});}
  void showBars(){bars.forward();scheduleHide();}
  void toggleBars(){if(bars.value>0.5){hideTimer?.cancel();bars.reverse();}else{showBars();}}
  @override void dispose(){hideTimer?.cancel();bars.dispose();if(holding)unawaited(player.setRate(oldRate));super.dispose();}
  String time(Duration d){final h=d.inHours;final m=d.inMinutes.remainder(60).toString().padLeft(2,'0');final s=d.inSeconds.remainder(60).toString().padLeft(2,'0');return h>0?'$h:$m:$s':'$m:$s';}
  Future<void> seekBy(int seconds)async{final end=player.state.duration.inMilliseconds;final target=(player.state.position.inMilliseconds+seconds*1000).clamp(0,end).toInt();await player.seek(Duration(milliseconds:target));}
  Future<void> full()async{
    if(widget.fullscreen){Navigator.pop(context);return;}
    hideTimer?.cancel();
    try{
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if(!mounted)return;
      await Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(backgroundColor:Colors.black,body:Center(child:BooruPlayer(controller:widget.controller,title:widget.title,fullscreen:true)))));
    }finally{await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);if(mounted)showBars();}
  }
  Widget button(PlayerSymbol symbol,String tooltip,VoidCallback tap)=>IconButton(tooltip:tooltip,onPressed:tap,visualDensity:VisualDensity.compact,icon:PlayerIcon(symbol,size:widget.fullscreen?20:18,color:Colors.white));
  Future<void> settings()async{
    hideTimer?.cancel();
    await showModalBottomSheet<void>(context:context,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
      const ListTile(title:Text('播放速度')),
      Wrap(alignment:WrapAlignment.center,spacing:8,children:[for(final rate in <double>[.25,.5,.75,1,1.25,1.5,1.75,2,2.5,3])ChoiceChip(label:Text('${rate}x'),selected:player.state.rate==rate,onSelected:(_){player.setRate(rate);Navigator.pop(ctx);})]),
      ListTile(leading:const PlayerIcon(PlayerSymbol.volumeHigh),title:const Text('音量'),subtitle:StreamBuilder<double>(stream:player.stream.volume,initialData:player.state.volume,builder:(_,s)=>Slider(value:(s.data??100).clamp(0,100).toDouble(),max:100,onChanged:player.setVolume))),
    ])));
    if(mounted)showBars();
  }
  @override Widget build(BuildContext context)=>ColoredBox(color:Colors.black,child:Stack(fit:StackFit.expand,children:[
    AspectCorrectedVideo(controller:widget.controller,controls:null),
    LayoutBuilder(builder:(context,c)=>GestureDetector(behavior:HitTestBehavior.opaque,onTap:toggleBars,onDoubleTapDown:locked?null:(d){final x=d.localPosition.dx/c.maxWidth;if(x<.33){unawaited(seekBy(-10));}else if(x>.67){unawaited(seekBy(10));}else{unawaited(player.playOrPause());}showBars();},onDoubleTap:locked?null:(){},onLongPressStart:locked?null:(_){oldRate=player.state.rate;holding=true;player.setRate(2);setState((){});},onLongPressEnd:locked?null:(_){player.setRate(oldRate);setState(()=>holding=false);},onHorizontalDragStart:locked?null:(_){hideTimer?.cancel();seekValue=player.state.position.inMilliseconds.toDouble();},onHorizontalDragUpdate:locked?null:(d){setState(()=>seekValue=((seekValue??0)+d.delta.dx/c.maxWidth*90000).clamp(0,player.state.duration.inMilliseconds.toDouble()).toDouble());},onHorizontalDragEnd:locked?null:(_){if(seekValue!=null)player.seek(Duration(milliseconds:seekValue!.round()));setState(()=>seekValue=null);showBars();},onHorizontalDragCancel:(){setState(()=>seekValue=null);showBars();})),
    if(holding)const Align(alignment:Alignment.topCenter,child:Padding(padding:EdgeInsets.all(12),child:PlayerHudMessage(symbol:PlayerSymbol.speed,text:'2x'))),
    if(seekValue!=null)Center(child:Text(time(Duration(milliseconds:seekValue!.round())),style:const TextStyle(color:Colors.white,fontSize:22,shadows:[Shadow(blurRadius:6,color:Colors.black)]))),
    Align(alignment:Alignment.topCenter,child:ToolbarFadeVisibility(animation:bars,child:DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.black87,Colors.transparent])),child:SafeArea(bottom:false,child:Row(children:[
      if(widget.fullscreen)button(PlayerSymbol.back,'返回',()=>Navigator.pop(context)),
      Expanded(child:Text(widget.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:13))),
      button(locked?PlayerSymbol.lock:PlayerSymbol.lockOpen,'锁定',(){setState(()=>locked=!locked);showBars();}),
      if(!locked)button(PlayerSymbol.more,'播放器设置',settings),
    ]))))),
    if(!locked)Align(alignment:Alignment.bottomCenter,child:ToolbarFadeVisibility(animation:bars,child:DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.bottomCenter,end:Alignment.topCenter,colors:[Colors.black87,Colors.transparent])),child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),child:StreamBuilder<Duration>(stream:player.stream.position,initialData:player.state.position,builder:(context,s){
      final total=player.state.duration;final max=total.inMilliseconds>0?total.inMilliseconds.toDouble():1.0;final position=seekValue??(s.data??Duration.zero).inMilliseconds.toDouble();
      return Column(mainAxisSize:MainAxisSize.min,children:[
        SizedBox(height:20,child:SliderTheme(data:SliderTheme.of(context).copyWith(trackHeight:4,thumbShape:const RoundSliderThumbShape(enabledThumbRadius:6),overlayShape:const RoundSliderOverlayShape(overlayRadius:10),inactiveTrackColor:Colors.white30),child:Slider(value:position.clamp(0,max).toDouble(),max:max,onChangeStart:(_)=>hideTimer?.cancel(),onChanged:(v)=>setState(()=>seekValue=v),onChangeEnd:(v){player.seek(Duration(milliseconds:v.round()));setState(()=>seekValue=null);showBars();}))),
        Row(children:[
          StreamBuilder<bool>(stream:player.stream.playing,initialData:player.state.playing,builder:(_,v)=>button(v.data==true?PlayerSymbol.pause:PlayerSymbol.play,'播放 / 暂停',(){player.playOrPause();showBars();})),
          Expanded(child:Text('${time(Duration(milliseconds:position.round()))} / ${time(total)}',maxLines:1,style:const TextStyle(color:Colors.white,fontSize:11))),
          StreamBuilder<double>(stream:player.stream.volume,initialData:player.state.volume,builder:(_,v)=>button(volumeSymbolFor((v.data??100)/100),'静音',(){player.setVolume((v.data??100)>0?0:100);showBars();})),
          TextButton(onPressed:settings,child:const Text('倍速',style:TextStyle(color:Colors.white,fontSize:11))),
          button(widget.fullscreen?PlayerSymbol.exitFullscreen:PlayerSymbol.fullscreen,'全屏',full),
        ]),
      ]);
    }))))),
  ]));
}
