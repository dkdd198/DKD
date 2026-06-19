import 'package:flutter/material.dart';

/// App-wide messenger key so non-widget code (e.g. the FCM service) can show
/// SnackBars without a BuildContext.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
