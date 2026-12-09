import 'package:flutter/widgets.dart';

/// The app's root navigator, shared by the router and by screens that
/// need to open a page after changing route (Edit order on the Pay
/// screen goes home, then opens the cart over it).
final rootNavigatorKey = GlobalKey<NavigatorState>();
