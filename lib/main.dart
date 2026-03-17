import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/controller/global_controllers/inactivity_controller.dart';
import 'package:trax_guest_portal/controller/global_controllers/snackbar_message_controller.dart';
import 'package:trax_guest_portal/services/shared_pref_services.dart';
import 'package:trax_guest_portal/services/storage_services.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:trax_guest_portal/services/guest_firestore_services.dart';
import 'package:trax_guest_portal/theme/app_theme.dart';
import 'package:trax_guest_portal/theme/constants.dart';
import 'package:trax_guest_portal/utils/navigation/app_router.dart';
import 'package:trax_guest_portal/services/firestore_services/firestore_services.dart';
import 'package:trax_guest_portal/widgets/inactivity_listener.dart';
import 'package:url_strategy/url_strategy.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:nominatim_geocoding/nominatim_geocoding.dart';

import 'firebase_options.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting();
  tzdata.initializeTimeZones();
  setPathUrlStrategy();
  GoRouter.optionURLReflectsImperativeAPIs = true;

  await dotenv.load(fileName: "dotenv");
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NominatimGeocoding.init(reqCacheNum: 50);

  // Core services
  Get.lazyPut<SharedPrefServices>(() => SharedPrefServices(), fenix: true);
  Get.lazyPut<FirestoreServices>(() => FirestoreServices(), fenix: true);
  Get.lazyPut<StorageServices>(() => StorageServices(), fenix: true);
  Get.lazyPut<CloudFunctionsService>(() => CloudFunctionsService(),
      fenix: true);
  Get.lazyPut<GuestFirestoreServices>(() => GuestFirestoreServices(),
      fenix: true);

  // Guest controllers
  Get.put(SnackbarMessageController(), permanent: true);

  // Register controller immediately (synchronous) so router can find it.
  // Session restore runs in the background — the router shell shows a
  // loading indicator via isInitializing until it completes.
  final guestSession = Get.put(GuestSessionController(), permanent: true);
  guestSession.init(); // fire-and-forget — do NOT await
  Get.put(InactivityController(), permanent: true);

  await Constants.initAppInfo();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;
  late final TransitionBuilder _easyBuilder;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(); // ✅ once
    _easyBuilder = EasyLoading.init(); // ✅ once
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'Trax Guest Portal',
      theme: AppTheme.light,
      builder: (context, child) {
        final builtChild = _easyBuilder(context, child);
        return InactivityListener(child: builtChild);
      },
      routerConfig: _router, // ✅ use cached router
    );
  }
}
