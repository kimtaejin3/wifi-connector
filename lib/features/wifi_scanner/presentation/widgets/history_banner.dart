import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 기록 목록과 하단 메뉴 사이에만 놓는다. 다른 경로와 백그라운드에서는 뷰도 제거한다.
class HistoryBanner extends StatefulWidget {
  const HistoryBanner({super.key});

  @override
  State<HistoryBanner> createState() => _HistoryBannerState();
}

class _HistoryBannerState extends State<HistoryBanner> with WidgetsBindingObserver {
  bool get _visible =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      ModalRoute.isCurrentOf(context) == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS || !_visible) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      bottom: false,
      child: LayoutBuilder(
        builder: (_, limits) =>
            limits.maxWidth >= 320 && limits.maxHeight >= 200 ? const _IosBanner() : const SizedBox.shrink(),
      ),
    );
  }
}

class _IosBanner extends StatefulWidget {
  const _IosBanner();

  @override
  State<_IosBanner> createState() => _IosBannerState();
}

class _IosBannerState extends State<_IosBanner> {
  static const _viewType = 'wifi_lens/history_banner';
  MethodChannel? _channel;
  bool _loaded = false;

  Future<void> _onCreated(int id) async {
    final channel = _channel = MethodChannel('$_viewType/$id');
    channel.setMethodCallHandler((call) async {
      if (mounted) setState(() => _loaded = call.method == 'loaded');
    });
    await channel.invokeMethod<void>('load');
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel?.invokeMethod<void>('dispose');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: !_loaded,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          heightFactor: 1,
          child: SizedBox(
            width: 320,
            height: 50,
            child: UiKitView(viewType: _viewType, onPlatformViewCreated: _onCreated),
          ),
        ),
      ),
    );
  }
}
