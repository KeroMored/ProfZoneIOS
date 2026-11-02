import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/playlist_model.dart'; // ✅ استيراد PlaylistModel
import '../cubit/playlists_cubit.dart';
import '../cubit/playlists_state.dart';
import '../widgets/playlist_card.dart';
import 'create_playlist_screen.dart';

class TeacherPlaylistsScreen extends StatefulWidget {
  final String teacherId;

  const TeacherPlaylistsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<TeacherPlaylistsScreen> createState() => _TeacherPlaylistsScreenState();
}

class _TeacherPlaylistsScreenState extends State<TeacherPlaylistsScreen> {
  late final PlaylistsCubit _cubit;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _cubit = getIt();
    _cubit.loadTeacherPlaylists(widget.teacherId);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cubit.close();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _cubit.loadMorePlaylists(widget.teacherId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('البلاي ليستات'),
        elevation: 0,
      ),
      body: BlocProvider.value(
        value: _cubit,
        child: BlocConsumer<PlaylistsCubit, PlaylistsState>(
          listener: (context, state) {
            if (state is PlaylistsError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message), backgroundColor: Colors.red),
              );
            } else if (state is PlaylistDeleted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم حذف البلاي ليست بنجاح')),
              );
              _cubit.loadTeacherPlaylists(widget.teacherId);
            } else if (state is PlaylistCreated) {
              _cubit.loadTeacherPlaylists(widget.teacherId);
            }
          },
          builder: (context, state) {
            if (state is PlaylistsLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is PlaylistsLoaded || state is PlaylistsLoadingMore) {
              final playlists = state is PlaylistsLoaded
                  ? state.playlists
                  : (state as PlaylistsLoadingMore).currentPlaylists;

              if (playlists.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.video_library, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد بلاي ليستات بعد',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => _cubit.loadTeacherPlaylists(widget.teacherId),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: playlists.length + (state is PlaylistsLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == playlists.length) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final playlist = playlists[index];
                    return PlaylistCard(
                      playlist: playlist,
                      onTap: () {
                        context.push(
                          '/playlist-videos/${widget.teacherId}/${playlist.id}',
                          extra: {
                            'playlistTitle': playlist.title,
                            'accessType': playlist.accessType,
                          },
                        );
                      },
                      onEdit: () => _showEditPlaylistDialog(playlist), // ✅ إضافة التعديل
                      onDelete: () => _showDeleteDialog(playlist.id),
                    );
                  },
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPlaylistDialog,
        icon: const Icon(Icons.add),
        label: const Text('بلاي ليست جديدة'),
      ),
    );
  }

  Future<void> _showDeleteDialog(String playlistId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف البلاي ليست'),
        content: const Text('هل أنت متأكد من حذف هذه البلاي ليست وجميع الفيديوهات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (result == true) {
      _cubit.deletePlaylist(widget.teacherId, playlistId);
    }
  }

  Future<void> _showAddPlaylistDialog() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _cubit,
          child: CreatePlaylistScreen(teacherId: widget.teacherId),
        ),
      ),
    );

    if (result == true && mounted) {
      _cubit.loadTeacherPlaylists(widget.teacherId);
    }
  }

  // ✅ دالة جديدة للتعديل
  Future<void> _showEditPlaylistDialog(PlaylistModel playlist) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: _cubit,
          child: CreatePlaylistScreen(
            teacherId: widget.teacherId,
            playlistToEdit: playlist, // ✅ تمرير البيانات للتعديل
          ),
        ),
      ),
    );

    if (result == true && mounted) {
      _cubit.loadTeacherPlaylists(widget.teacherId);
    }
  }
}

