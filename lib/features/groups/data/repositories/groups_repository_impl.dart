// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'dart:async';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../datasources/groups_remote_datasource.dart';
import '../datasources/groups_local_datasource.dart';
import '../models/group_model.dart';

abstract class GroupsRepository {
  Future<Either<Failure, (List<GroupModel>, DocumentSnapshot?)>> getGroups({
    required String teacherId,
    String? grade,
    GroupStatus? status,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  });
  Future<Either<Failure, GroupModel>> getGroupById(String groupId);
  Future<Either<Failure, GroupModel>> createGroup({
    required String teacherId,
    required String name,
    required String grade,
    String? description,
  });
  Future<Either<Failure, GroupModel>> createGroupWithDetails({
    required String teacherId,
    required String name,
    required String grade,
    required String dayOfWeek,
    required String time,
    String? description,
  });
  Future<Either<Failure, void>> updateGroup(
    String groupId,
    Map<String, dynamic> updates,
  );
  Future<Either<Failure, void>> deleteGroup(String groupId);
  Future<Either<Failure, void>> archiveGroup(String groupId);
  Future<Either<Failure, void>> unarchiveGroup(String groupId);
  Future<Either<Failure, List<String>>> getGrades(String teacherId);
  Future<Either<Failure, Map<String, dynamic>>> getGroupStatistics(
    String groupId,
  );

  // Offline-First Methods
  Future<Either<Failure, List<GroupModel>>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  });
  Future<Either<Failure, bool>> hasCachedData(String teacherId);
}

class GroupsRepositoryImpl implements GroupsRepository {
  final GroupsRemoteDataSource remoteDataSource;
  final GroupsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  GroupsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, (List<GroupModel>, DocumentSnapshot?)>> getGroups({
    required String teacherId,
    String? grade,
    GroupStatus? status,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      // Try network first if connected
      var remoteSucceeded = false;
      if (await networkInfo.isConnected) {
        try {
          final (groups, lastDoc) = await remoteDataSource.getGroups(
            teacherId: teacherId,
            grade: grade,
            status: status,
            limit: limit,
            lastDocument: lastDocument,
          );

          // Cache groups for offline use
          await localDataSource.cacheGroups(groups);
          print('✅ Loaded ${groups.length} groups from network and cached');
          remoteSucceeded = true;

          return Right((groups, lastDoc));
        } catch (e) {
          print('! Network fetch failed, falling back to cache: $e');
          // Fall through to cache
        }
      }

      // Load from cache (offline or network failed)
      final cachedGroups = await localDataSource.getCachedGroups(teacherId);

      // كاش فاضي + إحنا معرفناش نجيب من السيرفر = مش معنى إن مفيش مجموعات.
      // بنرجّع خطأ عشان الصفحة تعرض "تعذر التحميل" بدل شاشة "إنشاء مجموعة"
      // اللي بتخلي المدرس يفتكر إن مجموعاته اتمسحت.
      if (cachedGroups.isEmpty && !remoteSucceeded) {
        return const Left(
          ServerFailure('تعذر تحميل المجموعات — جرّب تحديث الصفحة'),
        );
      }
      print('💾 Loaded ${cachedGroups.length} groups from cache');

      // Filter by status if needed
      List<GroupModel> filteredGroups = cachedGroups;
      if (status != null) {
        if (status == GroupStatus.archived) {
          filteredGroups = cachedGroups.where((g) => g.isArchived).toList();
        } else {
          filteredGroups = cachedGroups.where((g) => !g.isArchived).toList();
        }
      }

      // Filter by grade if needed
      if (grade != null && grade.isNotEmpty) {
        filteredGroups = filteredGroups.where((g) => g.grade == grade).toList();
      }

      // Sort by createdAt descending
      filteredGroups.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Apply limit
      if (filteredGroups.length > limit) {
        filteredGroups = filteredGroups.take(limit).toList();
      }

      return Right((filteredGroups, null)); // No lastDoc for cache
    } on FirebaseException catch (e) {
      print('❌ Firebase error in getGroups: ${e.message}');
      return Left(ServerFailure(e.message ?? 'فشل في تحميل المجموعات'));
    } catch (e) {
      print('❌ Error in getGroups: $e');
      return Left(CacheFailure('خطأ في تحميل البيانات'));
    }
  }

  @override
  Future<Either<Failure, GroupModel>> getGroupById(String groupId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final group = await remoteDataSource.getGroupById(groupId);
      return Right(group);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to get group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, GroupModel>> createGroup({
    required String teacherId,
    required String name,
    required String grade,
    String? description,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final group = await remoteDataSource.createGroup(
        teacherId: teacherId,
        name: name,
        grade: grade,
        description: description,
      );
      return Right(group);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to create group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, GroupModel>> createGroupWithDetails({
    required String teacherId,
    required String name,
    required String grade,
    required String dayOfWeek,
    required String time,
    String? description,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      // 1. Create group in Firebase
      final group = await remoteDataSource.createGroupWithDetails(
        teacherId: teacherId,
        name: name,
        grade: grade,
        dayOfWeek: dayOfWeek,
        time: time,
        description: description,
      );

      // 2. Cache the new group immediately for offline access
      try {
        await localDataSource.cacheGroup(group);
        print('✅ New group cached: ${group.name}');
      } catch (cacheError) {
        print('⚠️ Failed to cache new group: $cacheError');
        // Don't fail the whole operation if caching fails
      }

      return Right(group);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to create group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateGroup(
    String groupId,
    Map<String, dynamic> updates,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      // 1. Update in Firebase
      await remoteDataSource.updateGroup(groupId, updates);

      // 2. Update in cache
      try {
        final cachedGroup = await localDataSource.getCachedGroup(groupId);
        if (cachedGroup != null) {
          // Create updated group model
          final updatedGroup = GroupModel(
            id: cachedGroup.id,
            teacherId: cachedGroup.teacherId,
            name: updates['name'] ?? cachedGroup.name,
            grade: updates['grade'] ?? cachedGroup.grade,
            subject: updates['subject'] ?? cachedGroup.subject,
            dayOfWeek: updates['dayOfWeek'] ?? cachedGroup.dayOfWeek,
            time: updates['time'] ?? cachedGroup.time,
            description: updates['description'] ?? cachedGroup.description,
            studentIds: cachedGroup.studentIds,
            isActive: updates['isActive'] ?? cachedGroup.isActive,
            isArchived: updates['isArchived'] ?? cachedGroup.isArchived,
            createdAt: cachedGroup.createdAt,
            updatedAt: DateTime.now(),
            studentCount: cachedGroup.studentCount,
            pricePerMonth:
                updates['pricePerMonth'] ?? cachedGroup.pricePerMonth,
          );
          await localDataSource.updateCache(updatedGroup);
          print('✅ Group cache updated: $groupId');
        }
      } catch (cacheError) {
        print('⚠️ Failed to update cache: $cacheError');
      }

      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to update group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteGroup(String groupId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      // 1. Delete from Firebase
      await remoteDataSource.deleteGroup(groupId);

      // 2. Delete from cache
      try {
        await localDataSource.deleteCachedGroup(groupId);
        print('✅ Group removed from cache: $groupId');
      } catch (cacheError) {
        print('⚠️ Failed to delete from cache: $cacheError');
      }

      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to delete group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> archiveGroup(String groupId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      // 1. Archive in Firebase
      await remoteDataSource.archiveGroup(groupId);

      // 2. Update cache to mark as archived
      try {
        final cachedGroup = await localDataSource.getCachedGroup(groupId);
        if (cachedGroup != null) {
          final archivedGroup = GroupModel(
            id: cachedGroup.id,
            teacherId: cachedGroup.teacherId,
            name: cachedGroup.name,
            grade: cachedGroup.grade,
            subject: cachedGroup.subject,
            dayOfWeek: cachedGroup.dayOfWeek,
            time: cachedGroup.time,
            description: cachedGroup.description,
            studentIds: cachedGroup.studentIds,
            isActive: false,
            isArchived: true,
            createdAt: cachedGroup.createdAt,
            updatedAt: DateTime.now(),
            studentCount: cachedGroup.studentCount,
            pricePerMonth: cachedGroup.pricePerMonth,
          );
          await localDataSource.updateCache(archivedGroup);
          print('✅ Group archived in cache: $groupId');
        }
      } catch (cacheError) {
        print('⚠️ Failed to archive in cache: $cacheError');
      }

      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to archive group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> unarchiveGroup(String groupId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      await remoteDataSource.unarchiveGroup(groupId);
      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to unarchive group'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getGrades(String teacherId) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final grades = await remoteDataSource.getGrades(teacherId);
      return Right(grades);
    } catch (e) {
      return Right([]);
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getGroupStatistics(
    String groupId,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('No internet connection'));
    }

    try {
      final stats = await remoteDataSource.getGroupStatistics(groupId);
      return Right(stats);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? 'Failed to get statistics'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ============ OFFLINE-FIRST METHODS ============

  @override
  Future<Either<Failure, List<GroupModel>>> getTodayGroups({
    required String teacherId,
    required String dayOfWeek,
  }) async {
    try {
      print('📅 Loading today groups: $dayOfWeek');

      // 1. Try network first if connected
      if (await networkInfo.isConnected) {
        try {
          // Use optimized query that filters on server side
          final todayGroups = await remoteDataSource.getTodayGroups(
            teacherId: teacherId,
            dayOfWeek: dayOfWeek,
          );

          // Cache all groups for offline use
          final allGroupsResult = await remoteDataSource.getGroups(
            teacherId: teacherId,
            status: GroupStatus.active,
          );
          await localDataSource.cacheGroups(allGroupsResult.$1);

          print(
              '✅ Loaded ${todayGroups.length} groups for $dayOfWeek from network');

          // Return today's groups
          return Right(todayGroups);
        } catch (e) {
          print('⚠️ Network fetch failed, falling back to cache: $e');
          // Fall through to cache
        }
      }

      // 2. Load from cache (offline or network failed)
      final cachedGroups = await localDataSource.getTodayGroups(
        teacherId,
        dayOfWeek,
      );

      print('💾 Loaded ${cachedGroups.length} groups from cache');

      // Return cached data (empty list if none)
      return Right(cachedGroups);
    } on FirebaseException catch (e) {
      print('❌ Firebase error: ${e.message}');
      return Left(ServerFailure(e.message ?? 'فشل في تحميل الحصص'));
    } catch (e) {
      print('❌ Error loading today groups: $e');
      return Left(CacheFailure('خطأ في تحميل البيانات'));
    }
  }

  @override
  Future<Either<Failure, bool>> hasCachedData(String teacherId) async {
    try {
      final hasCache = await localDataSource.hasCachedGroups(teacherId);
      return Right(hasCache);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
