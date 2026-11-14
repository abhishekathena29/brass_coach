import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../practice/data/practice_store.dart';
import '../../domain/library_tracks.dart';
import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../widgets/track_card.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.store});

  final PracticeStore store;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _searchController;
  final _titleController = TextEditingController();
  final _focusController = TextEditingController();
  final _bpmController = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';
  bool _showAddForm = false;
  bool _adding = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _query = widget.store.data.librarySearch;
    _searchController = TextEditingController(text: _query);
  }

  void _saveSearchSoon() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      widget.store.save({'librarySearch': _query}).catchError((Object _) {});
    });
  }

  Future<void> _addPiece() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _adding = true;
      _error = null;
    });
    try {
      await widget.store.addPiece(
        name: _titleController.text.trim(),
        focus: _focusController.text.trim(),
        bpm: int.parse(_bpmController.text.trim()),
      );
      _titleController.clear();
      _focusController.clear();
      _bpmController.clear();
      if (mounted) {
        setState(() => _showAddForm = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Piece added to your library.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not add that piece: $error');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _selectTrack(LibraryTrack track) {
    unawaited(
      widget.store
          .save({
            'song': track.name,
            'customTitle': '',
            'customBpm': '',
            'selectedRecordingId': '',
            'selectedRecordingName': '',
            'focus': 'Practice with music',
            'speedPercent': 100,
          })
          .catchError((Object _) {}),
    );
    context.go('/practice/main?song=${Uri.encodeComponent(track.name)}');
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Please fill this in.' : null;

  @override
  void dispose() {
    final hasPendingSearch = _searchDebounce?.isActive ?? false;
    _searchDebounce?.cancel();
    if (hasPendingSearch) {
      widget.store.save({'librarySearch': _query}).catchError((Object _) {});
    }
    _searchController.dispose();
    _titleController.dispose();
    _focusController.dispose();
    _bpmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      AppColors.watch(context);
      final personal = widget.store.pieces
          .map(
            (piece) => LibraryTrack(
              piece.name,
              piece.focus,
              piece.level,
              PanelTone.sage,
              piece.bpm,
            ),
          )
          .toList();
      final allTracks = [...libraryTracks, ...personal];
      final query = _query.trim().toLowerCase();
      final matches = allTracks
          .where(
            (track) =>
                track.name.toLowerCase().contains(query) ||
                track.focus.toLowerCase().contains(query) ||
                track.level.toLowerCase().contains(query),
          )
          .toList();
      return ScreenScroll(
        children: [
          const ScreenTitle(
            title: 'Library',
            sub: 'Search pieces or add your own',
          ),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() => _query = value);
              _saveSearchSoon();
            },
            decoration: InputDecoration(
              hintText: 'Search title, focus, or level',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            tone: PanelTone.lilac,
            child: Material(
              color: Colors.transparent,
              child: ExpansionTile(
                initiallyExpanded: _showAddForm,
                onExpansionChanged: (value) =>
                    setState(() => _showAddForm = value),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: const Text('Add your own piece'),
                subtitle: const Text(
                  'Save any song or exercise with its tempo',
                ),
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Piece or exercise name',
                          ),
                          validator: _required,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _focusController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'What will you practice?',
                            hintText: 'E.g. articulation, range, phrasing',
                          ),
                          validator: _required,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _bpmController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Starting tempo (BPM)',
                          ),
                          validator: (value) {
                            final bpm = int.tryParse(value ?? '');
                            if (bpm == null || bpm < 40 || bpm > 240) {
                              return 'Enter a tempo from 40 to 240.';
                            }
                            return null;
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(color: AppColors.destructive),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _adding ? null : _addPiece,
                            child: Text(
                              _adding ? 'Saving…' : 'Add to my library',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${matches.length} ${matches.length == 1 ? 'piece' : 'pieces'}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (matches.isEmpty)
            Panel(
              tone: PanelTone.plain,
              bordered: true,
              child: const Text(
                'No pieces match that search. Add your own above.',
              ),
            )
          else
            for (final track in matches) ...[
              TrackCard(track: track, onSelect: () => _selectTrack(track)),
              const SizedBox(height: 12),
            ],
        ],
      );
    },
  );
}
