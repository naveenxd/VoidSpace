import 'dart:async';
import 'package:flutter/material.dart';
import 'package:void_space/app/feature_flags.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/services/background_enricher.dart';
import 'package:void_space/services/haptic_service.dart';
import 'package:void_space/services/rag_service.dart';
import 'package:void_space/ui/widgets/void_dialog.dart';

class HomeController extends ChangeNotifier {
  List<VoidItem> _allItems = [];
  List<VoidItem> _filteredItems = [];
  bool _loading = true;

  List<VoidItem> get filteredItems => _filteredItems;
  List<VoidItem> get allItems => _allItems;
  bool get loading => _loading;
  bool get isEmpty => _allItems.isEmpty;
  int get totalCount => _allItems.length;

  // VIEW MODE (Stream vs Compact Grid)
  bool _isGridMode = false;
  bool get isGridMode => _isGridMode;

  void toggleViewMode() {
    _isGridMode = !_isGridMode;
    HapticService.selection();
    notifyListeners();
  }

  // TYPE FILTER ('all', 'link', 'note', 'image', 'file')
  String _selectedType = 'all';
  String get selectedType => _selectedType;

  void setSelectedType(String type) {
    if (_selectedType == type) return;
    _selectedType = type;
    HapticService.selection();
    applyFilters(_currentQuery);
  }

  Map<String, int> get typeCounts {
    int links = 0, notes = 0, images = 0, files = 0;
    for (final item in _allItems) {
      switch (item.type.toLowerCase()) {
        case 'link':
          links++;
          break;
        case 'note':
          notes++;
          break;
        case 'image':
          images++;
          break;
        default:
          files++;
      }
    }
    return {
      'all': _allItems.length,
      'link': links,
      'note': notes,
      'image': images,
      'file': files,
    };
  }

  /// Surfaces up to 5 older items for the "Rediscover" revisit strip.
  List<VoidItem> get rediscoverItems {
    if (_allItems.length <= 3) return const [];
    final sorted = List<VoidItem>.from(_allItems)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return sorted.take(5).toList();
  }

  // SELECTION STATE
  final Set<String> _selectedIds = {};
  bool get isSelectionMode => _selectedIds.isNotEmpty;
  Set<String> get selectedIds => _selectedIds;
  int get selectedCount => _selectedIds.length;

  // TAG FILTERING STATE
  final Set<String> _selectedTags = {};
  List<String> _availableTags = [];

  Set<String> get selectedTags => _selectedTags;
  List<String> get availableTags => _availableTags;

  // SEARCH STATE
  String _currentQuery = '';
  String get currentQuery => _currentQuery;

  StreamSubscription<String>? _enrichmentSub;

  HomeController() {
    _load();
    _enrichmentSub = BackgroundEnricher.updates.listen((_) {
      _load();
    });
  }

  @override
  void dispose() {
    _enrichmentSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await VoidStore.all();
    _allItems = items;
    _filteredItems = items;
    _loading = false;
    _extractAvailableTags();
    notifyListeners();
    if (_currentQuery.isNotEmpty ||
        _selectedTags.isNotEmpty ||
        _selectedType != 'all') {
      applyFilters(_currentQuery);
    }
  }

  Future<void> refresh() async {
    await VoidStore.refresh();
    await _load();
  }

  void _extractAvailableTags() {
    final Set<String> tags = {};
    for (final item in _allItems) {
      tags.addAll(item.tags);
    }
    _availableTags = tags.toList()..sort();
  }

  bool _matchesTypeAndTags(VoidItem item) {
    final matchesType = switch (_selectedType) {
      'all' => true,
      'link' => item.type.toLowerCase() == 'link',
      'note' => item.type.toLowerCase() == 'note',
      'image' => item.type.toLowerCase() == 'image',
      'file' => item.type.toLowerCase() != 'link' &&
          item.type.toLowerCase() != 'note' &&
          item.type.toLowerCase() != 'image',
      _ => true,
    };
    final matchesTags = _selectedTags.isEmpty ||
        item.tags.any((tag) => _selectedTags.contains(tag));
    return matchesType && matchesTags;
  }

  Future<void> applyFilters(String query) async {
    _currentQuery = query.trim();
    final textResults = _textSearch(_currentQuery);

    if (isAiEnabled &&
        _currentQuery.length >= 3 &&
        RagService.isInitialized) {
      final semanticItems = await VoidStore.semanticSearch(_currentQuery);
      final mergedSet = <String>{};
      final mergedList = <VoidItem>[];

      for (final item in semanticItems) {
        if (mergedSet.add(item.id) && _matchesTypeAndTags(item)) {
          mergedList.add(item);
        }
      }
      for (final item in textResults) {
        if (mergedSet.add(item.id)) {
          mergedList.add(item);
        }
      }
      _filteredItems = mergedList;
    } else {
      _filteredItems = textResults;
    }
    notifyListeners();
  }

  List<VoidItem> _textSearch(String query) {
    final lowerQuery = query.toLowerCase();
    return _allItems.where((item) {
      final matchesSearch = query.isEmpty ||
          item.title.toLowerCase().contains(lowerQuery) ||
          (item.summary?.toLowerCase().contains(lowerQuery) ?? false) ||
          (item.tldr?.toLowerCase().contains(lowerQuery) ?? false) ||
          item.content.toLowerCase().contains(lowerQuery) ||
          item.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));

      return matchesSearch && _matchesTypeAndTags(item);
    }).toList();
  }

  void toggleTag(String tag) {
    if (_selectedTags.contains(tag)) {
      _selectedTags.remove(tag);
    } else {
      _selectedTags.add(tag);
    }
    HapticService.selection();
    applyFilters(_currentQuery);
  }

  void clearTagFilters() {
    _selectedTags.clear();
    HapticService.light();
    applyFilters(_currentQuery);
  }

  void toggleSelection(String id) {
    HapticService.selection();
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    notifyListeners();
  }

  Future<void> deleteSelected(BuildContext context) async {
    if (_selectedIds.isEmpty) return;

    final confirm = await VoidDialog.show(
      context: context,
      title: 'Move to Trash?',
      message:
          'Move ${_selectedIds.length} ${_selectedIds.length == 1 ? 'item' : 'items'} to Trash? You can restore them later.',
      confirmText: 'Move to Trash',
    );

    if (confirm == true) {
      await VoidStore.deleteMany(_selectedIds);
      _selectedIds.clear();
      HapticService.medium();
      await refresh();
    }
  }
}
