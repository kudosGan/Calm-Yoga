// Installing is only possible from a web page; other builds do nothing.
export 'install_prompt_none.dart'
    if (dart.library.js_interop) 'install_prompt_web.dart';
export 'install_state.dart';
