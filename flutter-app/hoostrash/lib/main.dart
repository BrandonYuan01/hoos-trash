import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/navbar.dart';
import 'screens/widgets/scroll.dart';
import 'package:firebase_auth/firebase_auth.dart';

// import 'package:cloud_firestore/cloud_firestore.dart';

// // Reset weekly + monthly scores if needed
// Future<void> checkAndResetLeaderboards() async {
//   final firestore = FirebaseFirestore.instance;
//   final configRef = firestore.collection('config').doc('leaderboard');
//   final configSnap = await configRef.get();

//   final now = DateTime.now();
//   final lastWeekly = (configSnap.data()?['lastWeeklyReset'] as Timestamp?)?.toDate() ?? DateTime(1970);
//   final lastMonthly = (configSnap.data()?['lastMonthlyReset'] as Timestamp?)?.toDate() ?? DateTime(1970);

//   // Weekly reset condition: Sunday
//   final isSunday = now.weekday == DateTime.sunday;
//   final isWeeklyResetDue = isSunday && now.difference(lastWeekly).inDays >= 7;

//   // Monthly reset condition: 1st day of month
//   final isFirstOfMonth = now.day == 1;
//   final isMonthlyResetDue = isFirstOfMonth && now.month != lastMonthly.month;

//   WriteBatch batch = firestore.batch();

//   // Weekly Reset
//   if (isWeeklyResetDue) {
//     final usersSnap = await firestore.collection('users').get();
//     for (var doc in usersSnap.docs) {
//       batch.update(doc.reference, {'weeklyScore': 0});
//     }
//     batch.update(configRef, {'lastWeeklyReset': Timestamp.now()});
//   }

//   // Monthly Reset
//   if (isMonthlyResetDue) {
//     final usersSnap = await firestore.collection('users').get();
//     for (var doc in usersSnap.docs) {
//       batch.update(doc.reference, {'monthlyScore': 0});
//     }
//     batch.update(configRef, {'lastMonthlyReset': Timestamp.now()});
//   }

//   await batch.commit();
// }

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // await checkAndResetLeaderboards();
  //await FirebaseAuth.instance.signOut();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HoosTrash',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0XFFCFE4AC)),
        useMaterial3: true,
      ),
      scrollBehavior: const NoBounceScrollBehavior(),
      home: const HomeScreen(),
    );
  }
}
