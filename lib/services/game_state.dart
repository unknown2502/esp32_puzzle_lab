import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_service.dart';
import '../data/levels.dart' show levels;

/// Global game progress — level unlocks, coins, shop, settings,
/// stars, streaks, achievements, stats, and daily challenges.
class GameState extends ChangeNotifier {
  GameState._();
  static final GameState instance = GameState._();

  // ── Persisted state ────────────────────────────────────────────────
  Set<int>  _unlockedLevels  = {0};
  Set<int>  _completedLevels = {};
  int       _totalCoins      = 0;
  Set<String> _ownedItems    = {};
  bool      _musicEnabled    = true;
  bool      _soundEnabled    = true;

  // ── Learning Modules (educational levels + quizzes) ────────────────
  // Keys are "moduleId:level" (level is 1-based, matching ModuleLevel.level).
  final Set<String> _completedModuleLevels = {};

  final Map<int, int> _descriptionChances = {};
  final Map<int, DateTime> _descriptionFirstUse = {};

  // ── Star Rating System ─────────────────────────────────────────────
  final Map<int, int> _levelStars = {};     // levelIndex → best star count (1–3)
  bool _hintUsedThisSession = false;        // reset each level attempt
  int  _noHintCompletions   = 0;            // count of levels completed without hints

  // ── Daily Login Streak ─────────────────────────────────────────────
  DateTime? _lastLoginDate;
  int       _streakCount       = 0;
  bool      _rewardClaimedToday = false;

  // ── Achievement System ─────────────────────────────────────────────
  Set<String> _unlockedAchievements = {};
  int         _totalCoinsEarned     = 0;    // lifetime coins (never decreases)

  // ── Player Stats ───────────────────────────────────────────────────
  int    _totalLevelsAttempted = 0;
  int    _totalWiresConnected  = 0;
  int    _totalBlocksArranged  = 0;
  int    _endlessWayHighScore  = 0;
  final Map<int, int> _fastestCompletion = {}; // levelIndex → fastest seconds

  // ── Daily Challenges ───────────────────────────────────────────────
  String?  _lastDailyChallengeDate;   // 'yyyy-MM-dd'
  bool     _dailyChallengeCompleted = false;

  // ── Level Session State ────────────────────────────────────────────
  int? _activeLevelIndex;
  int _currentLives = 3;
  int _secondsRemaining = 240;
  Timer? _levelTimer;
  bool _isTimerPaused = false;

  // ── Achievement popup callback ─────────────────────────────────────
  void Function(String achievementId)? onAchievementUnlocked;

  // ══════════════════════════════════════════════════════════════════════
  //  Getters
  // ══════════════════════════════════════════════════════════════════════
  Set<int>    get unlockedLevels  => Set.unmodifiable(_unlockedLevels);
  Set<int>    get completedLevels => Set.unmodifiable(_completedLevels);
  int         get totalCoins      => _totalCoins;
  Set<String> get ownedItems      => Set.unmodifiable(_ownedItems);
  bool        get musicEnabled    => _musicEnabled;
  bool        get soundEnabled    => _soundEnabled;

  int?        get activeLevelIndex => _activeLevelIndex;
  int         get currentLives     => _currentLives;
  int         get secondsRemaining => _secondsRemaining;
  bool        get isTimerPaused    => _isTimerPaused;

  // Star getters
  int getLevelStars(int levelIndex) => _levelStars[levelIndex] ?? 0;
  int get totalStars => _levelStars.values.fold(0, (a, b) => a + b);
  bool get hintUsedThisSession => _hintUsedThisSession;
  int get noHintCompletions => _noHintCompletions;

  // Streak getters
  int       get streakCount        => _streakCount;
  bool      get rewardClaimedToday => _rewardClaimedToday;
  DateTime? get lastLoginDate      => _lastLoginDate;

  // Achievement getters
  Set<String> get unlockedAchievements => Set.unmodifiable(_unlockedAchievements);
  bool hasAchievement(String id) => _unlockedAchievements.contains(id);
  int get totalCoinsEarned => _totalCoinsEarned;

  // Stats getters
  int get totalLevelsAttempted => _totalLevelsAttempted;
  int get totalWiresConnected  => _totalWiresConnected;
  int get totalBlocksArranged  => _totalBlocksArranged;
  int get endlessWayHighScore  => _endlessWayHighScore;
  int getFastestCompletion(int levelIndex) => _fastestCompletion[levelIndex] ?? 0;

  // Daily challenge getters
  bool get dailyChallengeCompleted => _dailyChallengeCompleted;
  String? get lastDailyChallengeDate => _lastDailyChallengeDate;

  bool isUnlocked(int levelIndex)  => _unlockedLevels.contains(levelIndex);
  bool isCompleted(int levelIndex) => _completedLevels.contains(levelIndex);
  bool ownsItem(String id)         => _ownedItems.contains(id);

  // ── Learning Module getters ────────────────────────────────────────
  static String _moduleKey(String moduleId, int level) => '$moduleId:$level';
  bool isModuleLevelCompleted(String moduleId, int level) =>
      _completedModuleLevels.contains(_moduleKey(moduleId, level));
  bool isModuleLevelUnlocked(String moduleId, int level) =>
      level <= 1 || _completedModuleLevels.contains(_moduleKey(moduleId, level - 1));
  int completedModuleLevelCount(String moduleId) {
    final prefix = '$moduleId:';
    int n = 0;
    for (final k in _completedModuleLevels) {
      if (k.startsWith(prefix)) n++;
    }
    return n;
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Init / Load / Save
  // ══════════════════════════════════════════════════════════════════════
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked  = prefs.getStringList('unlockedLevels')  ?? ['0'];
    final completed = prefs.getStringList('completedLevels') ?? [];
    _unlockedLevels  = unlocked.map(int.parse).toSet();
    _completedLevels = completed.map(int.parse).toSet();
    _totalCoins     = prefs.getInt('totalCoins')    ?? 300;
    final owned = prefs.getStringList('ownedItems');
    if (owned == null) {
      _ownedItems = {'led_red', 'resistor'};
    } else {
      _ownedItems = owned.toSet();
    }
    _musicEnabled   = prefs.getBool('musicEnabled') ?? true;
    _soundEnabled   = prefs.getBool('soundEnabled') ?? true;

    // ── Learning Modules ────────────────────────────────────────────
    _completedModuleLevels
        .addAll(prefs.getStringList('completedModuleLevels') ?? <String>[]);

    for (int i = 0; i < levels.length; i++) {
      _descriptionChances[i] = prefs.getInt('desc_chances_$i') ?? 5;
      final descTime = prefs.getInt('desc_first_use_$i');
      if (descTime != null) {
        _descriptionFirstUse[i] = DateTime.fromMillisecondsSinceEpoch(descTime);
      }
    }

    // ── Stars ────────────────────────────────────────────────────────
    for (int i = 0; i < levels.length; i++) {
      final s = prefs.getInt('levelStars_$i');
      if (s != null) _levelStars[i] = s;
    }
    _noHintCompletions = prefs.getInt('noHintCompletions') ?? 0;

    // ── Streak ───────────────────────────────────────────────────────
    final lastLogin = prefs.getInt('lastLoginDate');
    if (lastLogin != null) {
      _lastLoginDate = DateTime.fromMillisecondsSinceEpoch(lastLogin);
    }
    _streakCount        = prefs.getInt('streakCount') ?? 0;
    _rewardClaimedToday = prefs.getBool('rewardClaimedToday') ?? false;

    // ── Achievements ─────────────────────────────────────────────────
    final achs = prefs.getStringList('unlockedAchievements');
    _unlockedAchievements = achs?.toSet() ?? {};
    _totalCoinsEarned = prefs.getInt('totalCoinsEarned') ?? 0;

    // ── Stats ────────────────────────────────────────────────────────
    _totalLevelsAttempted = prefs.getInt('totalLevelsAttempted') ?? 0;
    _totalWiresConnected  = prefs.getInt('totalWiresConnected')  ?? 0;
    _totalBlocksArranged  = prefs.getInt('totalBlocksArranged')  ?? 0;
    _endlessWayHighScore  = prefs.getInt('endlessWayHighScore')  ?? 0;
    for (int i = 0; i < levels.length; i++) {
      final f = prefs.getInt('fastest_$i');
      if (f != null) _fastestCompletion[i] = f;
    }

    // ── Daily Challenge ──────────────────────────────────────────────
    _lastDailyChallengeDate  = prefs.getString('lastDailyChallengeDate');
    _dailyChallengeCompleted = prefs.getBool('dailyChallengeCompleted') ?? false;

    // Check if daily challenge date has changed (new day)
    final todayStr = _dateStr(DateTime.now());
    if (_lastDailyChallengeDate != todayStr) {
      _dailyChallengeCompleted = false;
    }

    // Check if reward claim is stale (new day)
    _checkRewardStaleness();

    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'unlockedLevels',  _unlockedLevels.map((e)  => e.toString()).toList());
    await prefs.setStringList(
        'completedLevels', _completedLevels.map((e) => e.toString()).toList());
    await prefs.setInt('totalCoins', _totalCoins);
    await prefs.setStringList('ownedItems', _ownedItems.toList());
    await prefs.setBool('musicEnabled', _musicEnabled);
    await prefs.setBool('soundEnabled', _soundEnabled);

    await prefs.setStringList(
        'completedModuleLevels', _completedModuleLevels.toList());

    final List<Future> futures = [];
    _descriptionChances.forEach((key, val) {
      futures.add(prefs.setInt('desc_chances_$key', val));
    });
    _descriptionFirstUse.forEach((key, val) {
      futures.add(prefs.setInt('desc_first_use_$key', val.millisecondsSinceEpoch));
    });
    for (int i = 0; i < levels.length; i++) {
      if (!_descriptionFirstUse.containsKey(i)) {
        futures.add(prefs.remove('desc_first_use_$i'));
      }
    }

    // Stars
    _levelStars.forEach((k, v) {
      futures.add(prefs.setInt('levelStars_$k', v));
    });
    futures.add(prefs.setInt('noHintCompletions', _noHintCompletions));

    // Streak
    if (_lastLoginDate != null) {
      futures.add(prefs.setInt('lastLoginDate', _lastLoginDate!.millisecondsSinceEpoch));
    }
    futures.add(prefs.setInt('streakCount', _streakCount));
    futures.add(prefs.setBool('rewardClaimedToday', _rewardClaimedToday));

    // Achievements
    futures.add(prefs.setStringList('unlockedAchievements', _unlockedAchievements.toList()));
    futures.add(prefs.setInt('totalCoinsEarned', _totalCoinsEarned));

    // Stats
    futures.add(prefs.setInt('totalLevelsAttempted', _totalLevelsAttempted));
    futures.add(prefs.setInt('totalWiresConnected', _totalWiresConnected));
    futures.add(prefs.setInt('totalBlocksArranged', _totalBlocksArranged));
    futures.add(prefs.setInt('endlessWayHighScore', _endlessWayHighScore));
    _fastestCompletion.forEach((k, v) {
      futures.add(prefs.setInt('fastest_$k', v));
    });

    // Daily challenge
    if (_lastDailyChallengeDate != null) {
      futures.add(prefs.setString('lastDailyChallengeDate', _lastDailyChallengeDate!));
    }
    futures.add(prefs.setBool('dailyChallengeCompleted', _dailyChallengeCompleted));

    await Future.wait(futures);
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Description Limit & Cooldown Logic
  // ══════════════════════════════════════════════════════════════════════
  void _checkDescriptionReset(int levelIndex) {
    final firstUse = _descriptionFirstUse[levelIndex];
    if (firstUse != null) {
      final diff = DateTime.now().difference(firstUse);
      if (diff.inSeconds >= 30 * 60) { // 30 minutes
        _descriptionChances[levelIndex] = 5;
        _descriptionFirstUse.remove(levelIndex);
        _save();
      }
    }
  }

  int getDescriptionChances(int levelIndex) {
    _checkDescriptionReset(levelIndex);
    return _descriptionChances[levelIndex] ?? 5;
  }

  Duration getDescriptionTimeLeft(int levelIndex) {
    _checkDescriptionReset(levelIndex);
    final firstUse = _descriptionFirstUse[levelIndex];
    if (firstUse == null) return Duration.zero;
    final target = firstUse.add(const Duration(minutes: 30));
    final diff = target.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool useDescription(int levelIndex) {
    _checkDescriptionReset(levelIndex);
    final int chances = _descriptionChances[levelIndex] ?? 5;
    if (chances <= 0) {
      AudioService.play('fail.mp3');
      return false;
    }

    if (chances == 5) {
      _descriptionFirstUse[levelIndex] = DateTime.now();
    }

    _descriptionChances[levelIndex] = chances - 1;
    _hintUsedThisSession = true;  // Mark hint used for star rating
    _save();
    AudioService.play('info.mp3');
    notifyListeners();
    return true;
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Star Rating System
  // ══════════════════════════════════════════════════════════════════════
  void markHintUsed() {
    _hintUsedThisSession = true;
  }

  /// Calculate stars: 1=completed, 2=fast(<120s used), 3=fast+all lives+no hints
  int calculateStars(int livesRemaining, int secsRemaining, bool hintUsed) {
    // 3 stars: all 3 lives, 120+ seconds remaining, no hints
    if (livesRemaining >= 3 && secsRemaining >= 120 && !hintUsed) return 3;
    // 2 stars: 120+ seconds remaining
    if (secsRemaining >= 120) return 2;
    // 1 star: completed
    return 1;
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Level Session State Management
  // ══════════════════════════════════════════════════════════════════════
  void startLevelSession(int levelIndex) {
    _levelTimer?.cancel();
    _activeLevelIndex = levelIndex;
    _currentLives = 3;
    _secondsRemaining = 240; // 4 minutes
    _isTimerPaused = false;
    _hintUsedThisSession = false;  // Reset hint flag for new session
    _totalLevelsAttempted++;
    _save();
    _levelTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isTimerPaused) return;
      if (_secondsRemaining > 0) {
        _secondsRemaining--;
        notifyListeners();
      } else {
        // Timer completed! Deduct a life
        _currentLives--;
        if (_currentLives > 0) {
          _secondsRemaining = 240; // reset to 4 minutes
          notifyListeners();
        } else {
          // Game Over!
          _levelTimer?.cancel();
          _levelTimer = null;
          _resetLevelWorkspaceProgress();
          notifyListeners();
        }
      }
    });
    notifyListeners();
  }

  void pauseLevelSession() {
    _isTimerPaused = true;
    notifyListeners();
  }

  void resumeLevelSession() {
    _isTimerPaused = false;
    notifyListeners();
  }

  void stopLevelSession() {
    _levelTimer?.cancel();
    _levelTimer = null;
    _activeLevelIndex = null;
    notifyListeners();
  }

  void stopLevelSessionSilently() {
    _levelTimer?.cancel();
    _levelTimer = null;
    _activeLevelIndex = null;
  }

  void deductLife() {
    if (_activeLevelIndex != null && _currentLives > 0) {
      _currentLives--;
      if (_currentLives <= 0) {
        _levelTimer?.cancel();
        _levelTimer = null;
        _resetLevelWorkspaceProgress();
        AudioService.play('fail.mp3');
      } else {
        AudioService.play('warning.mp3');
      }
      notifyListeners();
    }
  }

  Future<void> _resetLevelWorkspaceProgress() async {
    if (_activeLevelIndex != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('ws_$_activeLevelIndex');
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Level completion (with stars)
  // ══════════════════════════════════════════════════════════════════════
  Future<void> completeLevel(int levelIndex, int reward, {int stars = 1}) async {
    stopLevelSession();
    // Award coins only the FIRST time this level is completed
    if (!_completedLevels.contains(levelIndex)) {
      _totalCoins += reward;
      _totalCoinsEarned += reward;
      _completedLevels.add(levelIndex);
    }
    // Always unlock this level and the next one (if it exists)
    _unlockedLevels.add(levelIndex);
    if (levelIndex + 1 < levels.length) {
      _unlockedLevels.add(levelIndex + 1);
    }

    // Update best star rating
    final prev = _levelStars[levelIndex] ?? 0;
    if (stars > prev) {
      _levelStars[levelIndex] = stars;
    }

    // Track fastest completion time (240 - secondsRemaining = time used)
    final timeUsed = 240 - _secondsRemaining;
    final prevFastest = _fastestCompletion[levelIndex];
    if (prevFastest == null || timeUsed < prevFastest) {
      _fastestCompletion[levelIndex] = timeUsed;
    }

    // Track no-hint completions
    if (!_hintUsedThisSession) {
      _noHintCompletions++;
    }

    await _save();
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Learning Module completion
  // ══════════════════════════════════════════════════════════════════════
  /// Marks one educational module level complete, awards [reward] coins the
  /// first time only, and implicitly unlocks the next level.
  Future<void> completeModuleLevel(String moduleId, int level, int reward) async {
    final key = _moduleKey(moduleId, level);
    if (!_completedModuleLevels.contains(key)) {
      _completedModuleLevels.add(key);
      _totalCoins += reward;
      _totalCoinsEarned += reward;
    }
    await _save();
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Shop
  // ══════════════════════════════════════════════════════════════════════
  Future<bool> purchaseItem(String itemId, int price) async {
    if (_ownedItems.contains(itemId)) return true; // already owned
    if (_totalCoins < price) {
      AudioService.play('fail.mp3');
      return false;
    }
    _totalCoins -= price;
    _ownedItems.add(itemId);
    await _save();
    AudioService.play('purchase.mp3');
    notifyListeners();
    return true;
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Daily Login Streak & Rewards
  // ══════════════════════════════════════════════════════════════════════
  void _checkRewardStaleness() {
    if (_lastLoginDate != null) {
      final today = DateTime.now();
      final lastDate = DateTime(_lastLoginDate!.year, _lastLoginDate!.month, _lastLoginDate!.day);
      final todayDate = DateTime(today.year, today.month, today.day);
      if (todayDate.isAfter(lastDate)) {
        _rewardClaimedToday = false;
      }
    }
  }

  /// Check daily reward. Returns {streak, reward} map if reward is claimable, null otherwise.
  Map<String, int>? checkDailyReward() {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (_rewardClaimedToday) return null;

    if (_lastLoginDate == null) {
      // First ever login
      return {'streak': 1, 'reward': 25};
    }

    final lastDate = DateTime(_lastLoginDate!.year, _lastLoginDate!.month, _lastLoginDate!.day);
    final diff = todayDate.difference(lastDate).inDays;

    if (diff == 0) {
      // Same day, already handled
      if (_rewardClaimedToday) return null;
      return {'streak': _streakCount, 'reward': _getStreakReward(_streakCount)};
    } else if (diff == 1) {
      // Consecutive day! Streak continues
      return {'streak': _streakCount + 1, 'reward': _getStreakReward(_streakCount + 1)};
    } else {
      // Streak broken
      return {'streak': 1, 'reward': 25};
    }
  }

  /// Claim today's daily reward.
  Future<void> claimDailyReward() async {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (_lastLoginDate == null) {
      _streakCount = 1;
    } else {
      final lastDate = DateTime(_lastLoginDate!.year, _lastLoginDate!.month, _lastLoginDate!.day);
      final diff = todayDate.difference(lastDate).inDays;
      if (diff == 1) {
        _streakCount++;
      } else if (diff > 1) {
        _streakCount = 1;
      }
      // diff == 0 means same day — streak stays
    }

    final reward = _getStreakReward(_streakCount);
    _totalCoins += reward;
    _totalCoinsEarned += reward;
    _lastLoginDate = todayDate;
    _rewardClaimedToday = true;

    AudioService.play('purchase.mp3');
    await _save();
    notifyListeners();
  }

  int _getStreakReward(int streak) {
    if (streak >= 7) return 200;
    if (streak >= 6) return 150;
    if (streak >= 5) return 125;
    if (streak >= 4) return 100;
    if (streak >= 3) return 75;
    if (streak >= 2) return 50;
    return 25;
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Player Stats Tracking
  // ══════════════════════════════════════════════════════════════════════
  void incrementWiresConnected([int count = 1]) {
    _totalWiresConnected += count;
    _save();
  }

  void incrementBlocksArranged([int count = 1]) {
    _totalBlocksArranged += count;
    _save();
  }

  Future<void> updateEndlessWayHighScore(int score) async {
    if (score > _endlessWayHighScore) {
      _endlessWayHighScore = score;
      await _save();
      notifyListeners();
    }
  }

  String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ══════════════════════════════════════════════════════════════════════
  //  Settings
  // ══════════════════════════════════════════════════════════════════════
  Future<void> setMusicEnabled(bool v) async {
    _musicEnabled = v;
    await _save();
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool v) async {
    _soundEnabled = v;
    await _save();
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Reset
  // ══════════════════════════════════════════════════════════════════════
  Future<void> resetProgress() async {
    _unlockedLevels  = {0};
    _completedLevels = {};
    _totalCoins      = 300;
    _ownedItems      = {'led_red', 'resistor'};
    _descriptionChances.clear();
    _descriptionFirstUse.clear();
    _completedModuleLevels.clear();

    // Reset engagement features
    _levelStars.clear();
    _hintUsedThisSession = false;
    _noHintCompletions = 0;
    _lastLoginDate = null;
    _streakCount = 0;
    _rewardClaimedToday = false;
    _unlockedAchievements = {};
    _totalCoinsEarned = 0;
    _totalLevelsAttempted = 0;
    _totalWiresConnected = 0;
    _totalBlocksArranged = 0;
    _endlessWayHighScore = 0;
    _fastestCompletion.clear();
    _lastDailyChallengeDate = null;
    _dailyChallengeCompleted = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('unlockedLevels');
    await prefs.remove('completedLevels');
    await prefs.remove('totalCoins');
    await prefs.remove('ownedItems');
    await prefs.remove('completed_workspace_tutorial');
    await prefs.remove('completed_block_code_tutorial');
    await prefs.remove('completed_simulation_tutorial');
    await prefs.remove('completedModuleLevels');
    
    // Clear engagement data
    await prefs.remove('noHintCompletions');
    await prefs.remove('lastLoginDate');
    await prefs.remove('streakCount');
    await prefs.remove('rewardClaimedToday');
    await prefs.remove('unlockedAchievements');
    await prefs.remove('totalCoinsEarned');
    await prefs.remove('totalLevelsAttempted');
    await prefs.remove('totalWiresConnected');
    await prefs.remove('totalBlocksArranged');
    await prefs.remove('endlessWayHighScore');
    await prefs.remove('lastDailyChallengeDate');
    await prefs.remove('dailyChallengeCompleted');

    for (int i = 0; i < levels.length; i++) {
      await prefs.remove('ws_chances_$i');
      await prefs.remove('ws_first_use_$i');
      await prefs.remove('block_chances_$i');
      await prefs.remove('block_first_use_$i');
      await prefs.remove('desc_chances_$i');
      await prefs.remove('desc_first_use_$i');
      await prefs.remove('levelStars_$i');
      await prefs.remove('fastest_$i');
    }

    // Clear all saved workspace states for all levels
    final allKeys = prefs.getKeys();
    for (final key in allKeys) {
      if (key.startsWith('ws_')) {
        await prefs.remove(key);
      }
    }
    
    notifyListeners();
  }
}
