import 'dart:async';

import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:rooster/data/app_data.dart';
import 'package:rooster/data/app_version.dart';
import 'package:rooster/util/app_mixin.dart';
import 'package:material_ui/material_ui.dart';

class SplashPage extends StatefulWidget {
  SplashPage({super.key});
  final String version = appVersion;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with AppMixin {
  bool _showLonu = true;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2400), () {
      setState(() {
        _showLonu = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return _showLonu
        ? Center(
            child: SizedBox(
              width: AppData.instance.screenWidth,
              height: AppData.instance.screenHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _animatedLonuText(),
                  wh.verSpace(20),
                  wh.verSpace(20),
                  _versionText(),
                ],
              ),
            ),
          )
        : const Center(child: CircularProgressIndicator());
  }

  Widget _animatedLonuText() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        DefaultTextStyle(
          style: const TextStyle(
              fontSize: 120.0,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.bold,
              color: Colors.orange),
          child: AnimatedTextKit(
            animatedTexts: [
              ScaleAnimatedText('LO',
                  duration: const Duration(milliseconds: 2400)),
            ],
          ),
        ),
        DefaultTextStyle(
          style: const TextStyle(
              fontSize: 120.0,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.bold,
              color: Colors.lightBlue),
          child: AnimatedTextKit(
            animatedTexts: [
              ScaleAnimatedText('NU',
                  duration: const Duration(milliseconds: 2500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _versionText() {
    return Text('Versie ${widget.version}',
        style: const TextStyle(
            fontSize: 20.0,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.bold,
            color: Colors.blueAccent));
    // return DefaultTextStyle(
    //   style: const TextStyle(fontSize: 16.0, color: Colors.blueAccent),
    //   child: AnimatedTextKit(
    //     animatedTexts: [
    //       TyperAnimatedText('Trainingschema ${widget.version}',
    //           speed: const Duration(milliseconds: 80)),
    //     ],
    //   ),
    // );
  }
}
