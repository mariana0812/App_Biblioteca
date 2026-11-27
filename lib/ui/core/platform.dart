import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// En Android/iOS se puede usar la cámara para leer el código de barras.
bool get isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
