import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/models/announcement_model.dart';
import '../../../../core/services/database_service.dart';

class AnnouncementsProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<AnnouncementModel> _announcements = [];
  StreamSubscription? _announcementsSubscription;
  bool _isLoading = false;

  List<AnnouncementModel> get announcements => _announcements;
  bool get isLoading => _isLoading;

  AnnouncementsProvider() {
    _initAnnouncementsStream();
  }

  void _initAnnouncementsStream() {
    _isLoading = true;
    notifyListeners();
    _announcementsSubscription = _dbService.getAnnouncementsStream().listen((list) {
      _announcements = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> postAnnouncement({
    required String title,
    required String content,
    required String urgency,
  }) async {
    final newId = 'ann_${DateTime.now().millisecondsSinceEpoch}';
    final announcement = AnnouncementModel(
      id: newId,
      title: title,
      content: content,
      createdAt: DateTime.now(),
      urgency: urgency,
    );
    await _dbService.createAnnouncement(announcement);
  }

  @override
  void dispose() {
    _announcementsSubscription?.cancel();
    super.dispose();
  }
}
