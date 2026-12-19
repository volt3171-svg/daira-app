import 'dart:js_interop';

@JS('DairaPush.state')
external JSPromise<JSString> _state();

@JS('DairaPush.enable')
external JSPromise<JSString> _enable(JSString url, JSString key, JSString token, JSString uid);

@JS('DairaPush.disable')
external JSPromise<JSString> _disable(JSString url, JSString key, JSString token);

Future<String> webPushState() async {
  try {
    return (await _state().toDart).toDart;
  } catch (_) {
    return 'unsupported';
  }
}

Future<String> webPushEnable(String url, String key, String token, String uid) async {
  try {
    return (await _enable(url.toJS, key.toJS, token.toJS, uid.toJS).toDart).toDart;
  } catch (_) {
    return 'error';
  }
}

Future<String> webPushDisable(String url, String key, String token) async {
  try {
    return (await _disable(url.toJS, key.toJS, token.toJS).toDart).toDart;
  } catch (_) {
    return 'error';
  }
}
