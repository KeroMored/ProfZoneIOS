import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/qr_auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/data/repositories/qr_auth_repository_impl.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/qr_login_cubit.dart';
import '../../features/admin/data/repositories/admin_repository.dart';
import '../../features/admin/presentation/cubit/admin_cubit.dart';
import '../../features/home/data/datasources/dashboard_remote_datasource.dart';
import '../../features/home/data/datasources/student_dashboard_remote_datasource.dart';
import '../../features/home/data/repositories/dashboard_repository_impl.dart';
import '../../features/home/data/repositories/student_dashboard_repository_impl.dart';
import '../../features/home/presentation/cubit/dashboard_cubit.dart';
import '../../features/home/presentation/cubit/student_dashboard_cubit.dart';
import '../../features/students/data/datasources/students_remote_datasource.dart';
import '../../features/students/data/repositories/students_repository_impl.dart';
import '../../features/students/presentation/cubit/students_cubit.dart';
import '../../features/groups/data/datasources/groups_remote_datasource.dart';
import '../../features/groups/data/datasources/groups_local_datasource.dart';
import '../../features/groups/data/repositories/groups_repository_impl.dart';
import '../../features/groups/presentation/cubit/groups_cubit.dart';
import '../../features/attendance/data/datasources/attendance_local_datasource.dart';
import '../../features/attendance/data/datasources/attendance_remote_datasource.dart';
import '../../features/attendance/data/services/attendance_sync_service.dart';
import '../../features/attendance/domain/services/bulk_sync_service.dart';
import '../../features/attendance/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance/presentation/cubit/attendance_cubit.dart';
import '../../features/payments/data/datasources/payments_remote_datasource.dart';
import '../../features/payments/data/repositories/payments_repository_impl.dart';
import '../../features/payments/presentation/cubit/payments_cubit.dart';
import '../../features/reports/data/datasources/reports_remote_datasource.dart';
import '../../features/reports/data/repositories/reports_repository_impl.dart';
import '../../features/reports/data/services/excel_service.dart';
import '../../features/reports/data/services/pdf_service.dart';
import '../../features/reports/presentation/cubit/reports_cubit.dart';
import '../../features/settings/data/datasources/settings_local_datasource.dart';
import '../../features/settings/data/datasources/settings_remote_datasource.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/public_home/data/datasources/public_teachers_remote_datasource.dart';
import '../../features/public_home/data/repositories/public_teachers_repository.dart';
import '../../features/public_home/presentation/cubit/public_home_cubit.dart';
import '../../features/exams/data/datasources/exams_local_datasource.dart';
import '../../features/exams/data/datasources/exams_remote_datasource.dart';
import '../../features/exams/data/repositories/exams_repository_impl.dart';
import '../../features/exams/presentation/cubit/exams_cubit.dart';
import '../../features/playlists/data/datasources/playlists_remote_datasource.dart';
import '../../features/playlists/data/datasources/videos_remote_datasource.dart';
import '../../features/playlists/data/datasources/unlocks_remote_datasource.dart';
import '../../features/playlists/data/repositories/playlists_repository_impl.dart';
import '../../features/playlists/data/repositories/videos_repository_impl.dart';
import '../../features/playlists/data/repositories/unlocks_repository_impl.dart';
import '../../features/playlists/domain/repositories/playlists_repository.dart';
import '../../features/playlists/domain/repositories/videos_repository.dart';
import '../../features/playlists/domain/repositories/unlocks_repository.dart';
import '../../features/playlists/presentation/cubit/playlists_cubit.dart';
import '../../features/playlists/presentation/cubit/videos_cubit.dart';
import '../../features/playlists/presentation/cubit/unlocks_cubit.dart';
import '../../features/live_streaming/data/datasources/live_streaming_remote_datasource.dart';
import '../../features/live_streaming/data/repositories/live_streaming_repository_impl.dart';
import '../../features/live_streaming/domain/repositories/live_streaming_repository.dart';
import '../../features/live_streaming/presentation/cubit/live_streaming_cubit.dart';
import '../network/network_info.dart';
import '../database/app_database.dart';

final getIt = GetIt.instance;

Future<void> setupInjection() async {
  // External Dependencies
  final sharedPreferences = await SharedPreferences.getInstance();
  getIt.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

  final database = AppDatabase();
  getIt.registerLazySingleton<AppDatabase>(() => database);

  getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  getIt.registerLazySingleton<FirebaseFirestore>(
      () => FirebaseFirestore.instance);
  getIt.registerLazySingleton<FirebaseStorage>(() => FirebaseStorage.instance);
  getIt.registerLazySingleton<FirebaseFunctions>(() => FirebaseFunctions.instance);

  getIt.registerLazySingleton<InternetConnection>(
      () => InternetConnection.createInstance(
        checkInterval: const Duration(seconds: 3),
        useDefaultOptions: false,
        customCheckOptions: [
          InternetCheckOption(uri: Uri.parse('https://dns.google.com')),
          InternetCheckOption(uri: Uri.parse('https://www.google.com')),
          InternetCheckOption(uri: Uri.parse('https://cloudflare.com')),
        ],
      ));




  getIt.registerLazySingleton<Uuid>(() => const Uuid());

  // Core
  getIt.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(getIt<InternetConnection>()),
  );

  // Auth Feature
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(
      firebaseAuth: getIt(),
      firestore: getIt(),
      // GoogleSignIn will be instantiated internally
    ),
  );

  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(
      sharedPreferences: getIt(),
    ),
  );

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerLazySingleton(
    () => AuthCubit(authRepository: getIt()),
  );

  // Admin Feature
  getIt.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(
      firestore: getIt(),
      authDataSource: getIt(),
      firebaseFunctions: getIt(),
    ),
  );

  getIt.registerFactory(
    () => AdminCubit(
      adminRepository: getIt(),
      authRepository: getIt(),
    ),
  );

  // QR Auth Feature
  getIt.registerLazySingleton<QRAuthRemoteDataSource>(
    () => QRAuthRemoteDataSourceImpl(
      firestore: getIt(),
      firebaseAuth: getIt(),
    ),
  );

  getIt.registerLazySingleton<QRAuthRepository>(
    () => QRAuthRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
      firestore: getIt(),
    ),
  );

  getIt.registerFactory(
    () => QRLoginCubit(
      repository: getIt(),
      localDataSource: getIt(),
    ),
  );

  // Home/Dashboard Feature (Teacher)
  getIt.registerLazySingleton<DashboardRemoteDataSource>(
    () => DashboardRemoteDataSourceImpl(
      firestore: getIt(),
    ),
  );

  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => DashboardCubit(
      repository: getIt(),
    ),
  );

  // Home/Dashboard Feature (Student)
  getIt.registerLazySingleton<StudentDashboardRemoteDataSource>(
    () => StudentDashboardRemoteDataSourceImpl(
      firestore: getIt(),
    ),
  );

  getIt.registerLazySingleton<StudentDashboardRepository>(
    () => StudentDashboardRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => StudentDashboardCubit(
      repository: getIt(),
    ),
  );

  // Students Management Feature
  getIt.registerLazySingleton<StudentsRemoteDataSource>(
    () => StudentsRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<StudentsRepository>(
    () => StudentsRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => StudentsCubit(
      repository: getIt(),
    ),
  );

  // Groups Management Feature
  getIt.registerLazySingleton<GroupsRemoteDataSource>(
    () => GroupsRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<GroupsLocalDataSource>(
    () => GroupsLocalDataSourceImpl(
      db: getIt(),
    ),
  );

  getIt.registerLazySingleton<GroupsRepository>(
    () => GroupsRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => GroupsCubit(
      repository: getIt(),
    ),
  );

  // Attendance Feature
  getIt.registerLazySingleton<AttendanceLocalDataSource>(
    () => AttendanceLocalDataSourceImpl(
      db: getIt(),
    ),
  );

  getIt.registerLazySingleton<AttendanceRemoteDataSource>(
    () => AttendanceRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<AttendanceSyncService>(
    () => AttendanceSyncService(
      localDataSource: getIt(),
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerLazySingleton<BulkSyncService>(
    () => BulkSyncService(
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(
      localDataSource: getIt(),
      remoteDataSource: getIt(),
      syncService: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => AttendanceCubit(
      repository: getIt(),
      syncService: getIt(),
      networkInfo: getIt(),
      uuid: getIt(),
      bulkSyncService: getIt(),
    ),
  );

  // Payments Feature
  getIt.registerLazySingleton<PaymentsRemoteDataSource>(
    () => PaymentsRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<PaymentsRepository>(
    () => PaymentsRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => PaymentsCubit(
      repository: getIt(),
      uuid: getIt(),
    ),
  );

  // Reports Feature
  getIt.registerLazySingleton<PDFService>(
    () => PDFService(),
  );

  getIt.registerLazySingleton<ExcelService>(
    () => ExcelService(),
  );

  getIt.registerLazySingleton<ReportsRemoteDataSource>(
    () => ReportsRemoteDataSourceImpl(
      firestore: getIt(),
    ),
  );

  getIt.registerLazySingleton<ReportsRepository>(
    () => ReportsRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => ReportsCubit(
      repository: getIt(),
      pdfService: getIt(),
      excelService: getIt(),
      uuid: getIt(),
    ),
  );

  // Settings Feature
  getIt.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(
      sharedPreferences: getIt(),
    ),
  );

  getIt.registerLazySingleton<SettingsRemoteDataSource>(
    () => SettingsRemoteDataSourceImpl(
      firestore: getIt(),
      firebaseAuth: getIt(),
    ),
  );

  getIt.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => SettingsCubit(
      repository: getIt(),
      firebaseAuth: getIt(),
    ),
  );

  // Public Home Feature
  getIt.registerLazySingleton<PublicTeachersRemoteDataSource>(
    () => PublicTeachersRemoteDataSourceImpl(
      firestore: getIt(),
    ),
  );

  getIt.registerLazySingleton<PublicTeachersRepository>(
    () => PublicTeachersRepositoryImpl(
      remoteDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => PublicHomeCubit(
      repository: getIt(),
    ),
  );

  // Exams Feature
  getIt.registerLazySingleton<ExamsLocalDataSource>(
    () => ExamsLocalDataSourceImpl(
      sharedPreferences: getIt(),
    ),
  );

  getIt.registerLazySingleton<ExamsRemoteDataSource>(
    () => ExamsRemoteDataSourceImpl(
      firestore: getIt(),
    ),
  );

  getIt.registerLazySingleton<ExamsRepository>(
    () => ExamsRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerFactory(
    () => ExamsCubit(
      repository: getIt(),
    ),
  );

  // Playlists Feature
  getIt.registerLazySingleton<PlaylistsRemoteDataSource>(
    () => PlaylistsRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<VideosRemoteDataSource>(
    () => VideosRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<UnlocksRemoteDataSource>(
    () => UnlocksRemoteDataSourceImpl(
      firestore: getIt(),
      uuid: getIt(),
    ),
  );

  getIt.registerLazySingleton<PlaylistsRepository>(
    () => PlaylistsRepositoryImpl(
      remoteDataSource: getIt(),
    ),
  );

  getIt.registerLazySingleton<VideosRepository>(
    () => VideosRepositoryImpl(
      remoteDataSource: getIt(),
    ),
  );

  getIt.registerLazySingleton<UnlocksRepository>(
    () => UnlocksRepositoryImpl(
      remoteDataSource: getIt(),
    ),
  );

  getIt.registerFactory(
    () => PlaylistsCubit(
      playlistsRepository: getIt(),
      unlocksRepository: getIt(),
    ),
  );

  getIt.registerFactory(
    () => VideosCubit(
      repository: getIt(),
    ),
  );

  getIt.registerFactory(
    () => UnlocksCubit(
      repository: getIt(),
    ),
  );

  // Live Streaming Feature
  getIt.registerLazySingleton<LiveStreamingRemoteDataSource>(
    () => LiveStreamingRemoteDataSourceImpl(
      firestore: getIt(),
      functions: getIt(),
      auth: getIt(),
    ),
  );

  getIt.registerLazySingleton<LiveStreamingRepository>(
    () => LiveStreamingRepositoryImpl(
      remoteDataSource: getIt(),
    ),
  );

  getIt.registerFactory(
    () => LiveStreamingCubit(
      repository: getIt(),
    ),
  );
}