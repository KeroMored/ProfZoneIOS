import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../cubit/playlists_cubit.dart';
import '../cubit/playlists_state.dart';
import '../widgets/student_playlist_card.dart';

class StudentTeacherPlaylistsScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final String studentId;
  final List<String> studentGroupIds;

  const StudentTeacherPlaylistsScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    required this.studentId,
    required this.studentGroupIds,
  });

  @override
  State<StudentTeacherPlaylistsScreen> createState() =>
      _StudentTeacherPlaylistsScreenState();
}

class _StudentTeacherPlaylistsScreenState
    extends State<StudentTeacherPlaylistsScreen> {
  late final PlaylistsCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = getIt();
    _cubit.loadTeacherPlaylists(widget.teacherId);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          'فيديوهات ${widget.teacherName}',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocProvider.value(
        value: _cubit,
        child: BlocBuilder<PlaylistsCubit, PlaylistsState>(
          builder: (context, state) {
            if (state is PlaylistsLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is PlaylistsError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        _cubit.loadTeacherPlaylists(widget.teacherId);
                      },
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              );
            }

            if (state is PlaylistsLoaded) {
              if (state.playlists.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.video_library_outlined,
                          size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد فيديوهات متاحة',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  _cubit.loadTeacherPlaylists(widget.teacherId);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.playlists.length,
                  itemBuilder: (context, index) {
                    final playlist = state.playlists[index];
                    return StudentPlaylistCard(
                      playlist: playlist,
                      studentId: widget.studentId,
                      studentGroupIds: widget.studentGroupIds,
                      teacherName: widget.teacherName,
                    );
                  },
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }
}

