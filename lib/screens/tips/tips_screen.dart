import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/daily_tips_pack.dart';
import '../../models/personal_note.dart';
import '../../models/public_tip.dart';
import '../../services/database_helper.dart';
import '../../services/draft_translator_service.dart';
import '../../services/firebase_bootstrap.dart';
import '../../services/firebase_tips_service.dart';
import '../../services/public_tips_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/empty_state_card.dart';
import '../../widgets/language_picker_sheet.dart';

class TipsScreen extends StatefulWidget {
  final VoidCallback? onNotesChanged;

  const TipsScreen({super.key, this.onNotesChanged});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Public / Admin extra tips state
  final TextEditingController _publicSearchCtrl = TextEditingController();
  List<PublicTip> _publicTips = [];
  DateTime? _publicFetchedAt;
  bool _publicFromCache = true;
  bool _publicLoading = true;
  String? _publicError;
  String _publicCategory = 'সব';

  // Personal notes state
  final TextEditingController _noteSearchCtrl = TextEditingController();
  List<PersonalNote> _notes = [];
  bool _notesLoading = true;
  String _noteCategory = 'সব';

  bool get _isAdmin => FirebaseTipsService.instance.isAdmin;

  void _onAdminChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    FirebaseTipsService.instance.isAdminNotifier.addListener(_onAdminChanged);
    _initPublicTips();
    _loadNotes();
  }

  @override
  void dispose() {
    FirebaseTipsService.instance.isAdminNotifier
        .removeListener(_onAdminChanged);
    _tabController.dispose();
    _publicSearchCtrl.dispose();
    _noteSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initPublicTips() async {
    final cached = PublicTipsService.instance.loadCachedTips();
    if (mounted) {
      setState(() {
        _publicTips = cached.tips;
        _publicFetchedAt = cached.fetchedAt;
        _publicFromCache = true;
        _publicLoading = cached.tips.isEmpty;
      });
    }
    await _refreshPublicTips(silentIfCached: cached.tips.isEmpty);
  }

  Future<void> _refreshPublicTips({bool silentIfCached = false}) async {
    if (!silentIfCached && mounted) {
      setState(() {
        _publicLoading = _publicTips.isEmpty;
        _publicError = null;
      });
    }
    final result = await FirebaseTipsService.instance.fetchPublicTips();
    if (!mounted) return;
    setState(() {
      _publicTips = result.tips;
      _publicFetchedAt = result.fetchedAt;
      _publicFromCache = result.fromCache;
      _publicError = result.errorMessage;
      _publicLoading = false;
    });
  }

  Future<void> _loadNotes() async {
    final items = await DatabaseHelper.instance.getPersonalNotes();
    if (!mounted) return;
    setState(() {
      _notes = items;
      _notesLoading = false;
    });
  }

  List<String> get _availablePublicCategories {
    final categories = <String>{'সব', ...AppConstants.publicTipCategories};
    for (final tip in _publicTips) {
      if (tip.category.isNotEmpty) {
        categories.add(tip.category);
      }
    }
    return categories.toList();
  }

  bool _matchesPublicTip(PublicTip tip, String query, bool isEnglish) {
    final matchesCategory =
        _publicCategory == 'সব' || tip.category == _publicCategory;
    if (!matchesCategory) return false;
    if (query.isEmpty) return true;
    final localizedCat =
        AppText.categoryLabel(tip.category, isEnglish: isEnglish).toLowerCase();
    return tip.titleBn.toLowerCase().contains(query) ||
        tip.bodyBn.toLowerCase().contains(query) ||
        tip.titleEn.toLowerCase().contains(query) ||
        tip.bodyEn.toLowerCase().contains(query) ||
        tip.title.toLowerCase().contains(query) ||
        tip.content.toLowerCase().contains(query) ||
        tip.category.toLowerCase().contains(query) ||
        localizedCat.contains(query) ||
        tip.author.toLowerCase().contains(query);
  }

  List<PublicTip> _filteredExtraTips(bool isEnglish) {
    final query = _publicSearchCtrl.text.trim().toLowerCase();
    return _publicTips
        .where((tip) => _matchesPublicTip(tip, query, isEnglish))
        .toList();
  }

  List<PersonalNote> _filteredNotes(bool isEnglish) {
    final query = _noteSearchCtrl.text.trim().toLowerCase();
    return _notes.where((note) {
      final matchesCategory =
          _noteCategory == 'সব' || note.category == _noteCategory;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      final localizedCat =
          AppText.categoryLabel(note.category, isEnglish: isEnglish)
              .toLowerCase();
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query) ||
          note.category.toLowerCase().contains(query) ||
          localizedCat.contains(query);
    }).toList();
  }

  Color _categoryColor(AppPalette p, String category) {
    switch (category) {
      case 'ত্বকের যত্ন':
        return p.primary;
      case 'খাবার/ট্রিগার':
        return p.severityModerate;
      case 'ঘুম ও চাপ':
        return p.info;
      case 'ডাক্তারের পরামর্শ':
        return p.severityLow;
      default:
        return p.accent;
    }
  }

  Color _categoryBg(AppPalette p, String category) {
    switch (category) {
      case 'ত্বকের যত্ন':
        return p.primaryLight;
      case 'খাবার/ট্রিগার':
        return p.severityModerateBg;
      case 'ঘুম ও চাপ':
        return p.infoBg;
      case 'ডাক্তারের পরামর্শ':
        return p.severityLowBg;
      default:
        return p.accentLight;
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final p = context.palette;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: isError ? p.danger : p.snackBarBg,
        content: Text(
          message,
          style: TextStyle(color: isError ? Colors.white : p.snackBarFg),
        ),
      ),
    );
  }

  Future<bool> _openGitHubTipsEditor() async {
    final en = context.isEnglish;
    final uri = Uri.parse(AppConstants.tipsGitHubEditUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        _showSnack(
          en
              ? 'Opening GitHub editor — paste the JSON into public/tips.json and commit.'
              : 'GitHub এডিটর খোলা হচ্ছে—public/tips.json-এর tips তালিকায় JSON পেস্ট করে কমিট করুন।',
        );
        return true;
      }
    } catch (_) {
      // Fall through to clipboard fallback below.
    }

    try {
      await Clipboard.setData(
        const ClipboardData(text: AppConstants.tipsGitHubEditUrl),
      );
      _showSnack(
        en
            ? 'Could not open browser — GitHub edit link copied.'
            : 'ব্রাউজার খোলা যায়নি—GitHub এডিট লিংক কপি করা হয়েছে।',
      );
    } catch (_) {
      _showSnack(
        en
            ? 'Could not open browser or copy link.'
            : 'ব্রাউজার খোলা যায়নি এবং লিংক কপি করা সম্ভব হয়নি।',
        isError: true,
      );
    }
    return false;
  }

  Future<void> _openAuthorPublishHelper() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AuthorPublishHelperSheet(
        onOpenGitHubEditor: _openGitHubTipsEditor,
        onShowFeedback: _showSnack,
      ),
    );
  }

  Future<void> _openAdminLogin() async {
    final en = context.isEnglish;
    if (!FirebaseTipsService.instance.isAvailable) {
      final initFailed = FirebaseTipsService.instance.initFailed;
      final missingKeys = FirebaseTipsService.instance.missingConfigKeys;
      final hasBucket = FirebaseTipsService.instance.hasStorageBucket;
      final errorDetail = FirebaseTipsService.instance.initErrorDetail;

      await showDialog<void>(
        context: context,
        builder: (ctx) {
          final p = ctx.palette;
          return AlertDialog(
            title: Text(
              initFailed
                  ? ctx.tr('Firebase চালু করা যায়নি', 'Firebase failed to start')
                  : ctx.tr(
                      'Firebase কনফিগার করা নেই',
                      'Firebase is not configured',
                    ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    initFailed
                        ? ctx.tr(
                            'এই বিল্ডে প্রয়োজনীয় FIREBASE_* কী পাওয়া গেছে, কিন্তু Firebase চালু হতে পারেনি। GitHub Secrets/Variables-এর মানগুলো যাচাই করে নতুন Release APK বিল্ড করুন।',
                            'Required FIREBASE_* keys were found in this build, but Firebase failed to initialize. Verify your GitHub Secrets/Variables and rebuild.',
                          )
                        : ctx.tr(
                            'সরাসরি টিপস প্রকাশের জন্য এই বিল্ডে নিচের প্রয়োজনীয় FIREBASE_* কীগুলো পাওয়া যায়নি। GitHub Settings → Secrets and variables → Actions-এ যুক্ত করে নতুন Release APK বিল্ড করুন।',
                            'Required FIREBASE_* keys are missing in this build. Add them in GitHub Settings → Secrets and variables → Actions and rebuild.',
                          ),
                    style: const TextStyle(fontSize: 13.5, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (initFailed && errorDetail.isNotEmpty) ...[
                          Text(
                            ctx.tr(
                              'ত্রুটি কোড: $errorDetail',
                              'Error: $errorDetail',
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.danger,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (!initFailed && missingKeys.isNotEmpty) ...[
                          Text(
                            ctx.tr(
                              'ফাঁকা থাকা আবশ্যক কী (${BnFormat.digits(missingKeys.length)}/৪):',
                              'Missing required keys (${missingKeys.length}/4):',
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...missingKeys.map(
                            (key) => Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cancel_outlined,
                                    size: 15,
                                    color: p.danger,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      key,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            Icon(
                              hasBucket
                                  ? Icons.check_circle_outline
                                  : Icons.info_outline,
                              size: 15,
                              color: hasBucket ? p.severityLow : p.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${FirebaseBootstrap.keyStorageBucket}: '
                                '${hasBucket ? ctx.tr("সেট করা আছে", "set") : ctx.tr("ফাঁকা (ঐচ্ছিক)", "empty (optional)")}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ctx.tr(
                      'বর্তমানে অ্যাপটি অফলাইন দৈনিক অটো-টিপস, ক্যাশ ও GitHub টিপস ফিডে স্বাভাবিকভাবে চলছে।',
                      'The app continues to work normally with offline daily auto tips, cache, and the GitHub feed.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                      height: 1.48,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (!initFailed && missingKeys.isNotEmpty)
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: missingKeys.join('\n')),
                    );
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                    _showSnack(
                      en
                          ? 'Missing FIREBASE_* key names copied.'
                          : 'ফাঁকা FIREBASE_* কী-এর নামগুলো কপি করা হয়েছে।',
                    );
                  },
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  label: Text(ctx.tr('কী-এর নাম কপি করুন', 'Copy key names')),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(ctx.tr('ঠিক আছে', 'OK')),
              ),
            ],
          );
        },
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _AdminLoginDialog(),
    );
    if (ok == true && mounted) {
      _showSnack(
        en
            ? 'Admin login successful.'
            : 'অ্যাডমিন হিসেবে লগইন সফল হয়েছে।',
      );
      await _refreshPublicTips(silentIfCached: true);
    }
  }

  Future<void> _signOutAdmin() async {
    final en = context.isEnglish;
    await FirebaseTipsService.instance.signOutAdmin();
    if (!mounted) return;
    _showSnack(
      en
          ? 'Signed out from admin account.'
          : 'অ্যাডমিন অ্যাকাউন্ট থেকে লগআউট হয়েছে।',
    );
  }

  Future<void> _openAdminTipEditor({PublicTip? existing}) async {
    final en = context.isEnglish;
    if (!_isAdmin) {
      _showSnack(
        en
            ? 'Only authorized admins can publish tips.'
            : 'শুধুমাত্র অনুমোদিত অ্যাডমিন টিপস প্রকাশ করতে পারবেন।',
        isError: true,
      );
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AdminTipEditorSheet(existing: existing),
    );
    if (saved == true && mounted) {
      _showSnack(
        existing == null
            ? (en
                ? 'New extra tip published.'
                : 'নতুন টিপস সরাসরি প্রকাশিত হয়েছে।')
            : (en
                ? 'Tip updated successfully.'
                : 'টিপস সফলভাবে আপডেট হয়েছে।'),
      );
      await _refreshPublicTips(silentIfCached: true);
    }
  }

  Future<void> _deletePublicTip(PublicTip tip) async {
    if (!_isAdmin) return;
    final en = context.isEnglish;
    final displayTitle = tip.localizedTitle(en);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('টিপস মুছে ফেলবেন?', 'Delete this tip?')),
        content: Text(
          ctx.tr(
            '"$displayTitle" অ্যাডমিনের বাড়তি টিপস থেকে স্থায়ীভাবে মুছে যাবে।',
            '"$displayTitle" will be permanently removed from Extra Tips.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('মুছে ফেলুন', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseTipsService.instance.deleteTip(tip.id);
      if (!mounted) return;
      _showSnack(en ? 'Tip deleted.' : 'টিপসটি মুছে ফেলা হয়েছে।');
      await _refreshPublicTips(silentIfCached: true);
    } on FirebaseTipsException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openNoteEditor({PersonalNote? existing}) async {
    final en = context.isEnglish;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    var selectedCategory = (existing != null &&
            AppConstants.noteCategories.contains(existing.category))
        ? existing.category
        : AppConstants.noteCategories.first;
    var isPinned = existing?.isPinned ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        final sheetEn = ctx.isEnglish;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null
                            ? ctx.tr('নতুন ব্যক্তিগত নোট', 'New Personal Note')
                            : ctx.tr('নোট সম্পাদনা', 'Edit Note'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: titleCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: ctx.tr('শিরোনাম *', 'Title *'),
                          hintText: ctx.tr(
                            'যেমন: শীতের রাতের ময়েশ্চারাইজার নোট',
                            'e.g., Winter night moisturizer routine',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        decoration: InputDecoration(
                          labelText: ctx.tr('ক্যাটাগরি', 'Category'),
                          prefixIcon:
                              Icon(Icons.label_outline, color: p.primary),
                        ),
                        items: AppConstants.noteCategories
                            .map((cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(
                                    AppText.categoryLabel(
                                      cat,
                                      isEnglish: sheetEn,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: contentCtrl,
                        minLines: 4,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: ctx.tr('বিস্তারিত নোট *', 'Note details *'),
                          hintText: ctx.tr(
                            'আপনার পর্যবেক্ষণ, উপকারী অভ্যাস বা ডাক্তারকে জিজ্ঞাসার প্রশ্ন লিখুন...',
                            'Write your observations, helpful habits, or questions for your doctor...',
                          ),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        secondary: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: isPinned ? p.accent : p.textSecondary,
                        ),
                        title: Text(
                          ctx.tr('উপরে পিন করে রাখুন', 'Pin to top'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          ctx.tr(
                            'গুরুত্বপূর্ণ নোট সবসময় তালিকার শীর্ষে থাকবে',
                            'Important notes always stay at the top',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                        value: isPinned,
                        onChanged: (val) =>
                            setSheetState(() => isPinned = val),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (titleCtrl.text.trim().isEmpty ||
                              contentCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ctx.tr(
                                    'দয়া করে নোটের শিরোনাম ও বিস্তারিত উভয়ই লিখুন।',
                                    'Please enter both title and note details.',
                                  ),
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.of(ctx).pop(true);
                        },
                        icon: const Icon(Icons.save_outlined, size: 20),
                        label: Text(
                          existing == null
                              ? ctx.tr('নোট সংরক্ষণ করুন', 'Save Note')
                              : ctx.tr('আপডেট করুন', 'Update'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      final now = DateTime.now();
      final note = PersonalNote(
        id: existing?.id,
        title: titleCtrl.text.trim(),
        content: contentCtrl.text.trim(),
        category: selectedCategory,
        isPinned: isPinned,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (existing == null) {
        await DatabaseHelper.instance.insertPersonalNote(note);
        _showSnack(
          en ? 'Personal note saved.' : 'নতুন ব্যক্তিগত নোট সংরক্ষিত হয়েছে।',
        );
      } else {
        await DatabaseHelper.instance.updatePersonalNote(note);
        _showSnack(en ? 'Note updated.' : 'নোট আপডেট করা হয়েছে।');
      }
      widget.onNotesChanged?.call();
      await _loadNotes();
    }

    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  Future<void> _togglePin(PersonalNote note) async {
    final en = context.isEnglish;
    final updated = note.copyWith(
      isPinned: !note.isPinned,
      updatedAt: DateTime.now(),
    );
    await DatabaseHelper.instance.updatePersonalNote(updated);
    widget.onNotesChanged?.call();
    await _loadNotes();
    _showSnack(
      updated.isPinned
          ? (en ? 'Note pinned.' : 'নোটটি পিন করা হয়েছে।')
          : (en ? 'Note unpinned.' : 'পিন সরানো হয়েছে।'),
    );
  }

  Future<void> _deleteNote(PersonalNote note) async {
    if (note.id == null) return;
    final en = context.isEnglish;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('নোট মুছে ফেলবেন?', 'Delete note?')),
        content: Text(
          ctx.tr(
            '"${note.title}" স্থায়ীভাবে মুছে যাবে।',
            '"${note.title}" will be permanently deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('মুছে ফেলুন', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deletePersonalNote(note.id!);
      widget.onNotesChanged?.call();
      await _loadNotes();
      _showSnack(en ? 'Note deleted.' : 'নোটটি মুছে ফেলা হয়েছে।');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final en = context.isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('টিপস ও নোট', 'Tips & Notes')),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.tr(
              'ভাষা, টিপস প্রকাশ ও রিফ্রেশ',
              'Language, publish & refresh',
            ),
            icon: Icon(Icons.more_vert, color: p.textPrimary),
            onSelected: (value) {
              if (value == 'language') {
                LanguagePickerSheet.show(context);
              } else if (value == 'admin_publish') {
                _openAdminTipEditor();
              } else if (value == 'admin_login') {
                _openAdminLogin();
              } else if (value == 'admin_logout') {
                _signOutAdmin();
              } else if (value == 'publish') {
                _openAuthorPublishHelper();
              } else if (value == 'github') {
                _openGitHubTipsEditor();
              } else if (value == 'refresh') {
                _refreshPublicTips();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'language',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.language_rounded),
                  title: Text(
                    'Language / ভাষা (${AppText.languageName(context.langCode)})',
                  ),
                ),
              ),
              if (_tabController.index == 0) ...[
                const PopupMenuDivider(),
                if (_isAdmin) ...[
                  PopupMenuItem(
                    value: 'admin_publish',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.add_comment_outlined),
                      title: Text(
                        context.tr(
                          'সরাসরি টিপস প্রকাশ করুন',
                          'Publish extra tip',
                        ),
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'admin_logout',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.logout_outlined),
                      title: Text(context.tr('অ্যাডমিন লগআউট', 'Admin logout')),
                    ),
                  ),
                ] else
                  PopupMenuItem(
                    value: 'admin_login',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.admin_panel_settings_outlined),
                      title: Text(context.tr('অ্যাডমিন লগইন', 'Admin login')),
                    ),
                  ),
                PopupMenuItem(
                  value: 'publish',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.edit_note_outlined),
                    title: Text(
                      context.tr(
                        'লেখকের টিপস তৈরি ও প্রকাশ',
                        'Author JSON helper',
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'github',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.open_in_new),
                    title: Text(
                      context.tr('GitHub এডিটর খুলুন', 'Open GitHub editor'),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'refresh',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.refresh),
                    title: Text(
                      context.tr('টিপস রিফ্রেশ করুন', 'Refresh tips'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: p.primary,
          labelColor: p.primaryDark,
          unselectedLabelColor: p.textSecondary,
          labelStyle: TextStyle(
            fontFamily: AppTheme.fontFamilyFor(en ? 'en' : 'bn'),
            fontFamilyFallback:
                AppTheme.fontFamilyFallbackFor(en ? 'en' : 'bn'),
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: AppTheme.fontFamilyFor(en ? 'en' : 'bn'),
            fontFamilyFallback:
                AppTheme.fontFamilyFallbackFor(en ? 'en' : 'bn'),
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            Tab(text: context.tr('সবার টিপস', 'Shared Tips')),
            Tab(text: context.tr('আমার নোট', 'My Notes')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPublicTipsTab(p, en),
          _buildMyNotesTab(p, en),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.background,
          border: Border(
            top: BorderSide(color: p.border.withValues(alpha: 0.7)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: DisclaimerBanner(
              text: AppText.tipsDisclaimer(isEnglish: en),
            ),
          ),
        ),
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openNoteEditor(),
              icon: const Icon(Icons.note_add_outlined),
              label: Text(context.tr('নতুন নোট', 'New Note')),
            )
          : (_isAdmin
              ? FloatingActionButton.extended(
                  onPressed: () => _openAdminTipEditor(),
                  icon: const Icon(Icons.publish_outlined),
                  label: Text(context.tr('টিপস প্রকাশ', 'Publish Tip')),
                )
              : null),
    );
  }

  Widget _buildPublicTipsTab(AppPalette p, bool en) {
    final query = _publicSearchCtrl.text.trim().toLowerCase();
    final todayTip = DailyTipsPack.getTodayTip();
    final showTodayTip = _matchesPublicTip(todayTip, query, en);
    final extraTips = _filteredExtraTips(en);
    final categories = _availablePublicCategories;
    final updatedText = _publicFetchedAt != null
        ? (en
            ? 'Updated: ${AppText.dateShort(_publicFetchedAt!, isEnglish: true)}, ${AppText.time12(_publicFetchedAt!.hour, _publicFetchedAt!.minute, isEnglish: true)}'
            : 'সর্বশেষ আপডেট: ${BnFormat.dateShort(_publicFetchedAt!)}, ${BnFormat.time12(_publicFetchedAt!.hour, _publicFetchedAt!.minute)}')
        : '';

    return RefreshIndicator(
      color: p.primary,
      backgroundColor: p.surfaceElevated,
      onRefresh: () => _refreshPublicTips(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 12, 16, _isAdmin ? 96 : 24),
        children: [
          if (_isAdmin) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 18,
                    color: p.primaryDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      FirebaseTipsService.instance.adminEmail.isNotEmpty
                          ? (en
                              ? 'Admin mode: ${FirebaseTipsService.instance.adminEmail}'
                              : 'অ্যাডমিন মোড: ${FirebaseTipsService.instance.adminEmail}')
                          : (en ? 'Admin mode active' : 'অ্যাডমিন মোড সক্রিয়'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.primaryDark,
                        height: 1.48,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _signOutAdmin,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      context.tr('লগআউট', 'Logout'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          TextField(
            controller: _publicSearchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.tr('টিপস খুঁজুন...', 'Search tips...'),
              prefixIcon: Icon(Icons.search, color: p.textSecondary),
              suffixIcon: _publicSearchCtrl.text.isNotEmpty
                  ? IconButton(
                      tooltip: context.tr('মুছুন', 'Clear'),
                      icon: Icon(Icons.close, color: p.textMuted),
                      onPressed: () {
                        _publicSearchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final cat = categories[idx];
                return ChoiceChip(
                  label: Text(AppText.categoryLabel(cat, isEnglish: en)),
                  selected: _publicCategory == cat,
                  onSelected: (_) => setState(() => _publicCategory = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ---------- Section 1: Daily Auto Tip (always 1 offline tip) ----------
          if (showTodayTip) ...[
            _sectionLabelRow(
              p,
              icon: Icons.auto_awesome_outlined,
              label: context.tr('আজকের টিপস', "Today's Tip"),
              badgeText: AppText.dateShort(
                DateTime.now(),
                isEnglish: en,
              ),
              accent: p.primary,
              badgeBg: p.primaryLight,
            ),
            const SizedBox(height: 8),
            _buildPublicTipCard(
              p,
              todayTip,
              en,
              isDailyFeatured: true,
              allowAdminActions: false,
            ),
            const SizedBox(height: 18),
          ],

          // ---------- Section 2: Admin / Cloud Extra Tips ----------
          _sectionLabelRow(
            p,
            icon: Icons.verified_outlined,
            label: context.tr(
              'অ্যাডমিনের বাড়তি টিপস',
              'Extra Tips',
            ),
            badgeText: AppText.digits(extraTips.length, isEnglish: en),
            accent: p.accentText,
            badgeBg: p.accentLight,
          ),
          if (updatedText.isNotEmpty || _publicError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _publicError != null ? p.infoBg : p.primarySoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _publicError != null
                      ? p.info.withValues(alpha: 0.3)
                      : p.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _publicError != null
                        ? Icons.wifi_off_rounded
                        : (_publicFromCache
                            ? Icons.offline_pin_outlined
                            : Icons.cloud_done_outlined),
                    size: 16,
                    color: _publicError != null ? p.info : p.primaryDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _publicError ??
                          (_publicFromCache
                              ? (en
                                  ? 'Offline cache • $updatedText'
                                  : 'অফলাইন ক্যাশ • $updatedText')
                              : updatedText),
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                        height: 1.48,
                      ),
                    ),
                  ),
                  if (_publicError != null)
                    TextButton(
                      onPressed: () => _refreshPublicTips(),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        context.tr('আবার চেষ্টা', 'Retry'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (_publicLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator(color: p.primary)),
            )
          else if (_publicTips.isEmpty)
            EmptyStateCard(
              icon: Icons.verified_outlined,
              title: context.tr(
                'এখনো কোনো বাড়তি টিপস নেই',
                'No extra tips yet',
              ),
              subtitle: context.tr(
                'অ্যাডমিন নতুন টিপস প্রকাশ করলে এখানে দেখা যাবে। আজকের অটো-টিপস উপরেই থাকছে।',
                'Admin-published tips will appear here. Today\'s auto tip stays safely above.',
              ),
              actionLabel: context.tr('রিফ্রেশ করুন', 'Refresh'),
              onAction: () => _refreshPublicTips(),
            )
          else if (extraTips.isEmpty && !showTodayTip)
            EmptyStateCard(
              icon: Icons.search_off_outlined,
              title: context.tr('কোনো টিপস পাওয়া যায়নি', 'No matching tips'),
              subtitle: context.tr(
                'অন্য শব্দ দিয়ে খুঁজুন বা "সব" ক্যাটাগরি বেছে নিন।',
                'Try another search term or select "All".',
              ),
            )
          else if (extraTips.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                context.tr(
                  'এই ফিল্টারে কোনো বাড়তি টিপস পাওয়া যায়নি।',
                  'No extra tips match this filter.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: p.textMuted,
                  height: 1.5,
                ),
              ),
            )
          else
            ...extraTips.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildPublicTipCard(p, tip, en),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionLabelRow(
    AppPalette p, {
    required IconData icon,
    required String label,
    required String badgeText,
    required Color accent,
    required Color badgeBg,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              height: 1.48,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: accent,
              height: 1.48,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPublicTipCard(
    AppPalette p,
    PublicTip tip,
    bool en, {
    bool isDailyFeatured = false,
    bool allowAdminActions = true,
  }) {
    final badgeColor = _categoryColor(p, tip.category);
    final badgeBg = _categoryBg(p, tip.category);
    final parsedDate = tip.date.isNotEmpty ? DateTime.tryParse(tip.date) : null;
    final displayTitle = tip.localizedTitle(en);
    final displayBody = tip.localizedBody(en);
    final displayCategory = AppText.categoryLabel(tip.category, isEnglish: en);
    final displayAuthor = en && tip.author == 'সোরিয়াসিস সহায়িকা টিম'
        ? 'Psoriasis Care Team'
        : tip.author;

    return Card(
      color: isDailyFeatured ? p.primarySoft : p.surface,
      shape: isDailyFeatured
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: p.primary.withValues(alpha: 0.4),
                width: 1.3,
              ),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          displayCategory,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                            height: 1.48,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tip.isAuto ? p.primaryLight : p.accentLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: tip.isAuto
                                ? p.primary.withValues(alpha: 0.25)
                                : p.accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tip.isAuto
                                  ? Icons.auto_awesome_outlined
                                  : Icons.verified_outlined,
                              size: 11,
                              color: tip.isAuto ? p.primaryDark : p.accentText,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              tip.localizedSourceLabel(en),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color:
                                    tip.isAuto ? p.primaryDark : p.accentText,
                                height: 1.48,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (parsedDate != null) ...[
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      AppText.dateShort(parsedDate, isEnglish: en),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: p.textMuted,
                        height: 1.48,
                      ),
                    ),
                  ),
                ],
                if (allowAdminActions && _isAdmin && tip.id.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    icon: Icon(Icons.more_vert, color: p.textSecondary),
                    tooltip: context.tr('অ্যাডমিন অপশন', 'Admin options'),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openAdminTipEditor(existing: tip);
                      } else if (value == 'delete') {
                        _deletePublicTip(tip);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.tr('সম্পাদনা করুন', 'Edit')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.tr('মুছে ফেলুন', 'Delete')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              displayTitle,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
                height: 1.48,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              displayBody,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: p.textSecondary,
                height: 1.52,
              ),
            ),
            if (displayAuthor.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.menu_book_outlined, size: 14, color: p.textMuted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      displayAuthor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textMuted,
                        fontWeight: FontWeight.w500,
                        height: 1.48,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMyNotesTab(AppPalette p, bool en) {
    final filtered = _filteredNotes(en);
    final categories = ['সব', ...AppConstants.noteCategories];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        TextField(
          controller: _noteSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: context.tr('আমার নোট খুঁজুন...', 'Search my notes...'),
            prefixIcon: Icon(Icons.search, color: p.textSecondary),
            suffixIcon: _noteSearchCtrl.text.isNotEmpty
                ? IconButton(
                    tooltip: context.tr('মুছুন', 'Clear'),
                    icon: Icon(Icons.close, color: p.textMuted),
                    onPressed: () {
                      _noteSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final cat = categories[idx];
              return ChoiceChip(
                label: Text(AppText.categoryLabel(cat, isEnglish: en)),
                selected: _noteCategory == cat,
                onSelected: (_) => setState(() => _noteCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (_notesLoading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator(color: p.primary)),
          )
        else if (_notes.isEmpty)
          EmptyStateCard(
            icon: Icons.sticky_note_2_outlined,
            title: context.tr(
              'এখনো কোনো ব্যক্তিগত নোট নেই',
              'No personal notes yet',
            ),
            subtitle: context.tr(
              'আপনার জন্য উপকারী টিপস, ঘরোয়া যত্নের রুটিন বা ডাক্তারের সাথে আলোচনার প্রশ্ন লিখে রাখুন। এগুলো অফলাইনে ও Google Drive ব্যাকআপে সংরক্ষিত থাকবে এবং কখনোই স্বয়ংক্রিয়ভাবে অনুবাদ হবে না।',
              'Save routines, observations, or questions for your doctor. Notes stay offline, are included in Google Drive backup, and are never auto-translated.',
            ),
            actionLabel: context.tr('প্রথম নোট লিখুন', 'Write First Note'),
            onAction: () => _openNoteEditor(),
          )
        else if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.search_off_outlined,
            title: context.tr('মিল থাকা কোনো নোট নেই', 'No matching notes'),
            subtitle: context.tr(
              'অন্য শব্দ দিয়ে খুঁজুন বা ফিল্টার পরিবর্তন করুন।',
              'Try a different search or filter.',
            ),
          )
        else
          ...filtered.map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildPersonalNoteCard(p, note, en),
            ),
          ),
      ],
    );
  }

  /// Personal notes are NEVER auto-translated; user text is shown verbatim.
  Widget _buildPersonalNoteCard(AppPalette p, PersonalNote note, bool en) {
    final badgeColor = _categoryColor(p, note.category);
    final badgeBg = _categoryBg(p, note.category);

    return Card(
      shape: note.isPinned
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: p.accent.withValues(alpha: 0.55), width: 1.2),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openNoteEditor(existing: note),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 13, 8, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppText.categoryLabel(note.category, isEnglish: en),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                        height: 1.48,
                      ),
                    ),
                  ),
                  if (note.isPinned) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.accentLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.push_pin, size: 12, color: p.accent),
                          const SizedBox(width: 3),
                          Text(
                            context.tr('পিন করা', 'Pinned'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.accentText,
                              height: 1.48,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  IconButton(
                    tooltip: note.isPinned
                        ? context.tr('পিন সরান', 'Unpin')
                        : context.tr('পিন করুন', 'Pin'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 19,
                      color: note.isPinned ? p.accent : p.textMuted,
                    ),
                    onPressed: () => _togglePin(note),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 20, color: p.textSecondary),
                    onSelected: (value) {
                      if (value == 'edit') _openNoteEditor(existing: note);
                      if (value == 'pin') _togglePin(note);
                      if (value == 'delete') _deleteNote(note);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.tr('সম্পাদনা করুন', 'Edit')),
                      ),
                      PopupMenuItem(
                        value: 'pin',
                        child: Text(
                          note.isPinned
                              ? context.tr('পিন সরান', 'Unpin')
                              : context.tr('পিন করুন', 'Pin'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.tr('মুছে ফেলুন', 'Delete')),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        height: 1.48,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      note.content,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: p.textSecondary,
                        height: 1.52,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      en
                          ? 'Updated: ${AppText.relativeDate(note.updatedAt, isEnglish: true)}, ${AppText.time12(note.updatedAt.hour, note.updatedAt.minute, isEnglish: true)}'
                          : 'হালনাগাদ: ${BnFormat.relativeDate(note.updatedAt)}, ${BnFormat.time12(note.updatedAt.hour, note.updatedAt.minute)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: p.textMuted,
                        height: 1.48,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthorPublishHelperSheet extends StatefulWidget {
  final Future<bool> Function() onOpenGitHubEditor;
  final void Function(String message, {bool isError}) onShowFeedback;

  const _AuthorPublishHelperSheet({
    required this.onOpenGitHubEditor,
    required this.onShowFeedback,
  });

  @override
  State<_AuthorPublishHelperSheet> createState() =>
      _AuthorPublishHelperSheetState();
}

class _AuthorPublishHelperSheetState extends State<_AuthorPublishHelperSheet> {
  static const String _defaultAuthor = 'সোরিয়াসিস সহায়িকা টিম';

  late final String _todayIso;
  late final String _generatedId;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _authorCtrl;

  String _selectedCategory = AppConstants.publicTipCategories.first;
  String? _titleError;
  String? _bodyError;
  bool _copied = false;
  String? _statusMessage;
  bool _statusIsError = false;
  bool _statusIsInfo = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayIso = BnFormat.dateIso(now);
    final suffix =
        (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    _generatedId = 'manual-${_todayIso.replaceAll('-', '')}-$suffix';
    _titleCtrl = TextEditingController();
    _bodyCtrl = TextEditingController();
    _authorCtrl = TextEditingController(text: _defaultAuthor);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  PublicTip _buildPreviewTip() {
    final author = _authorCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    return PublicTip(
      id: _generatedId,
      category: _selectedCategory,
      title: title,
      content: body,
      titleBn: title,
      bodyBn: body,
      author: author.isEmpty ? _defaultAuthor : author,
      source: 'manual',
      date: _todayIso,
    );
  }

  void _onFieldChanged({bool clearTitle = false, bool clearBody = false}) {
    setState(() {
      if (clearTitle) _titleError = null;
      if (clearBody) _bodyError = null;
      _copied = false;
      _statusMessage = null;
      _statusIsError = false;
      _statusIsInfo = false;
    });
  }

  Future<void> _copyJson() async {
    final en = context.isEnglish;
    final titleEmpty = _titleCtrl.text.trim().isEmpty;
    final bodyEmpty = _bodyCtrl.text.trim().isEmpty;
    if (titleEmpty || bodyEmpty) {
      setState(() {
        _titleError = titleEmpty
            ? (en ? 'Enter a title.' : 'টিপসের শিরোনাম লিখুন।')
            : null;
        _bodyError = bodyEmpty
            ? (en ? 'Enter tip details.' : 'টিপসের বিস্তারিত লিখুন।')
            : null;
        _copied = false;
        _statusMessage = en
            ? 'Fill in both title and details before copying JSON.'
            : 'JSON কপি করার আগে শিরোনাম ও বিস্তারিত পূরণ করুন।';
        _statusIsError = true;
        _statusIsInfo = false;
      });
      return;
    }

    final jsonText = _buildPreviewTip().toFormattedJson();
    try {
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (!mounted) return;
      final msg = en
          ? 'Formatted JSON copied. Paste it inside tips array in public/tips.json.'
          : 'ফরম্যাট করা JSON কপি হয়েছে। GitHub এডিটরে public/tips.json-এর tips তালিকায় পেস্ট করুন।';
      setState(() {
        _copied = true;
        _statusMessage = msg;
        _statusIsError = false;
        _statusIsInfo = false;
      });
      widget.onShowFeedback(msg);
    } catch (_) {
      if (!mounted) return;
      final errMsg = en
          ? 'Could not copy JSON to clipboard.'
          : 'ক্লিপবোর্ডে JSON কপি করা যায়নি। আবার চেষ্টা করুন।';
      setState(() {
        _copied = false;
        _statusMessage = errMsg;
        _statusIsError = true;
        _statusIsInfo = false;
      });
      widget.onShowFeedback(errMsg, isError: true);
    }
  }

  Future<void> _openEditor() async {
    final en = context.isEnglish;
    final launched = await widget.onOpenGitHubEditor();
    if (!mounted) return;
    setState(() {
      _statusMessage = launched
          ? (en
              ? 'GitHub editor opened — paste the copied JSON into public/tips.json and commit.'
              : 'GitHub এডিটর খোলা হয়েছে—public/tips.json-এর tips তালিকায় কপি করা JSON পেস্ট করে কমিট করুন।')
          : (en
              ? 'Browser could not open — GitHub link copied.'
              : 'ব্রাউজার খোলা যায়নি—GitHub এডিট লিংক ক্লিপবোর্ডে কপি করা হয়েছে।');
      _statusIsError = false;
      _statusIsInfo = !launched;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final en = context.isEnglish;
    final previewJson = _buildPreviewTip().toFormattedJson();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.accentLight,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.edit_note_outlined,
                      color: p.accentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr(
                        'লেখকের টিপস তৈরি ও প্রকাশ',
                        'Author JSON Helper',
                      ),
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('বন্ধ করুন', 'Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: p.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'কোনো টোকেন বা পাসওয়ার্ড অ্যাপে সংরক্ষিত থাকে না। টিপস লিখে JSON কপি করুন, তারপর GitHub ওয়েব এডিটরে public/tips.json-এ যোগ করে কমিট করুন।',
                  'No tokens or passwords are stored in the app. Copy the JSON and commit it to public/tips.json via GitHub.',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onFieldChanged(clearTitle: true),
                decoration: InputDecoration(
                  labelText: context.tr('টিপসের শিরোনাম *', 'Tip title *'),
                  errorText: _titleError,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: context.tr('ক্যাটাগরি', 'Category'),
                  prefixIcon: Icon(Icons.label_outline, color: p.primary),
                ),
                items: AppConstants.publicTipCategories
                    .map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(AppText.categoryLabel(cat, isEnglish: en)),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    _selectedCategory = val;
                    _onFieldChanged();
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyCtrl,
                minLines: 3,
                maxLines: 6,
                onChanged: (_) => _onFieldChanged(clearBody: true),
                decoration: InputDecoration(
                  labelText: context.tr('টিপসের বিস্তারিত *', 'Tip details *'),
                  alignLabelWithHint: true,
                  errorText: _bodyError,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _authorCtrl,
                onChanged: (_) => _onFieldChanged(),
                decoration: InputDecoration(
                  labelText: context.tr('লেখকের নাম', 'Author'),
                  hintText: _defaultAuthor,
                  prefixIcon: Icon(Icons.person_outline, color: p.primary),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 190),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    previewJson,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontFamilyFallback: const [
                        AppTheme.notoBengaliFontFamily,
                        AppTheme.fontFamily,
                        'sans-serif',
                      ],
                      fontSize: 11.5,
                      color: p.textPrimary,
                      height: 1.48,
                    ),
                  ),
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? p.severityHighBg
                        : (_statusIsInfo ? p.infoBg : p.severityLowBg),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (_statusIsError
                              ? p.danger
                              : (_statusIsInfo ? p.info : p.severityLow))
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.textPrimary,
                      height: 1.48,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _copyJson,
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_outlined,
                  size: 19,
                ),
                label: Text(
                  _copied
                      ? context.tr('JSON কপি হয়েছে', 'JSON Copied')
                      : context.tr('JSON কপি করুন', 'Copy JSON'),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _openEditor,
                icon: const Icon(Icons.open_in_new, size: 19),
                label: Text(
                  context.tr('GitHub এডিটর খুলুন', 'Open GitHub Editor'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminLoginDialog extends StatefulWidget {
  const _AdminLoginDialog();

  @override
  State<_AdminLoginDialog> createState() => _AdminLoginDialogState();
}

class _AdminLoginDialogState extends State<_AdminLoginDialog> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _submitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final en = context.isEnglish;
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(
        () => _error = en
            ? 'Enter both email and password.'
            : 'ইমেইল ও পাসওয়ার্ড উভয়ই দিন।',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await FirebaseTipsService.instance.signInAdmin(
        email: email,
        password: password,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseTipsException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.admin_panel_settings_outlined, color: p.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(context.tr('অ্যাডমিন লগইন', 'Admin Login'))),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(
                'সরাসরি অ্যাডমিনের বাড়তি টিপস প্রকাশ, সম্পাদনা ও মুছতে অনুমোদিত Firebase অ্যাডমিন অ্যাকাউন্ট দিয়ে লগইন করুন।',
                'Sign in with an authorized Firebase admin account to publish, edit, or delete Extra Tips.',
              ),
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _emailCtrl,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('অ্যাডমিন ইমেইল', 'Admin email'),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passwordCtrl,
              enabled: !_submitting,
              obscureText: _obscurePassword,
              onSubmitted: (_) => _submitting ? null : _submit(),
              decoration: InputDecoration(
                labelText: context.tr('পাসওয়ার্ড', 'Password'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? context.tr('পাসওয়ার্ড দেখুন', 'Show password')
                      : context.tr('লুকান', 'Hide'),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                decoration: BoxDecoration(
                  color: p.severityHighBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: p.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 17, color: p.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        _error!,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.danger,
                          fontWeight: FontWeight.w600,
                          height: 1.48,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('এরর কপি করুন', 'Copy error'),
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.copy_outlined,
                        size: 16,
                        color: p.danger,
                      ),
                      onPressed: () async {
                        final msg = _error;
                        if (msg == null || msg.isEmpty) return;
                        final messenger = ScaffoldMessenger.of(context);
                        final copiedLabel = context.tr(
                          'এরর বার্তা কপি হয়েছে।',
                          'Error message copied.',
                        );
                        await Clipboard.setData(ClipboardData(text: msg));
                        if (!mounted) return;
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              backgroundColor: p.snackBarBg,
                              content: Text(
                                copiedLabel,
                                style: TextStyle(color: p.snackBarFg),
                              ),
                            ),
                          );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(context.tr('বাতিল', 'Cancel')),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.onPrimary,
                  ),
                )
              : Text(context.tr('লগইন করুন', 'Login')),
        ),
      ],
    );
  }
}

class _AdminTipEditorSheet extends StatefulWidget {
  final PublicTip? existing;

  const _AdminTipEditorSheet({this.existing});

  @override
  State<_AdminTipEditorSheet> createState() => _AdminTipEditorSheetState();
}

class _AdminTipEditorSheetState extends State<_AdminTipEditorSheet> {
  static const String _defaultAuthor = 'সোরিয়াসিস সহায়িকা টিম';

  late final TextEditingController _titleBnCtrl;
  late final TextEditingController _bodyBnCtrl;
  late final TextEditingController _titleEnCtrl;
  late final TextEditingController _bodyEnCtrl;
  late final TextEditingController _authorCtrl;
  late String _category;
  bool _saving = false;
  bool _translating = false;
  String? _error;
  String? _translateNote;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleBnCtrl = TextEditingController(text: e?.effectiveTitleBn ?? '');
    _bodyBnCtrl = TextEditingController(text: e?.effectiveBodyBn ?? '');
    _titleEnCtrl = TextEditingController(text: e?.titleEn ?? '');
    _bodyEnCtrl = TextEditingController(text: e?.bodyEn ?? '');
    _authorCtrl = TextEditingController(
      text: (e?.author.isNotEmpty ?? false) ? e!.author : _defaultAuthor,
    );
    _category =
        (e != null && AppConstants.publicTipCategories.contains(e.category))
            ? e.category
            : AppConstants.publicTipCategories.first;
  }

  @override
  void dispose() {
    _titleBnCtrl.dispose();
    _bodyBnCtrl.dispose();
    _titleEnCtrl.dispose();
    _bodyEnCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  Future<void> _translateToEn() async {
    final en = context.isEnglish;
    final bnTitle = _titleBnCtrl.text.trim();
    final bnBody = _bodyBnCtrl.text.trim();
    if (bnTitle.isEmpty && bnBody.isEmpty) {
      setState(() {
        _error = en
            ? 'Enter Bengali title or details first before translating.'
            : 'অনুবাদের আগে বাংলা শিরোনাম বা বিস্তারিত লিখুন।';
        _translateNote = null;
      });
      return;
    }

    setState(() {
      _translating = true;
      _error = null;
      _translateNote = null;
    });

    try {
      String? translatedTitle;
      String? translatedBody;
      if (bnTitle.isNotEmpty) {
        translatedTitle =
            await DraftTranslatorService.instance.translateBnToEn(bnTitle);
      }
      if (bnBody.isNotEmpty) {
        translatedBody =
            await DraftTranslatorService.instance.translateBnToEn(bnBody);
      }
      if (!mounted) return;
      setState(() {
        if (translatedTitle != null) _titleEnCtrl.text = translatedTitle;
        if (translatedBody != null) _bodyEnCtrl.text = translatedBody;
        _translateNote = en
            ? 'Draft English translation inserted. Please review and edit before saving.'
            : 'ইংরেজি খসড়া অনুবাদ বসানো হয়েছে। প্রকাশের আগে নিজে দেখে প্রয়োজনে এডিট করুন।';
        _translating = false;
      });
    } on DraftTranslationException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _translating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = en
            ? 'Translation failed. You can enter English text manually.'
            : 'অনুবাদ করা যায়নি। চাইলে নিজে ইংরেজি লিখুন।';
        _translating = false;
      });
    }
  }

  Future<void> _save() async {
    final en = context.isEnglish;
    final titleBn = _titleBnCtrl.text.trim();
    final bodyBn = _bodyBnCtrl.text.trim();
    final titleEn = _titleEnCtrl.text.trim();
    final bodyEn = _bodyEnCtrl.text.trim();
    final author = _authorCtrl.text.trim();

    if (titleBn.isEmpty || bodyBn.isEmpty) {
      setState(
        () => _error = en
            ? 'Enter both Bengali title and details.'
            : 'বাংলা শিরোনাম ও বিস্তারিত উভয়ই লিখুন।',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final todayIso = BnFormat.dateIso(DateTime.now());
      if (_isEditing) {
        final updated = widget.existing!.copyWith(
          title: titleBn,
          content: bodyBn,
          titleBn: titleBn,
          bodyBn: bodyBn,
          titleEn: titleEn,
          bodyEn: bodyEn,
          category: _category,
          author: author.isEmpty ? _defaultAuthor : author,
          date: widget.existing!.date.isNotEmpty
              ? widget.existing!.date
              : todayIso,
        );
        await FirebaseTipsService.instance.updateTip(updated);
      } else {
        await FirebaseTipsService.instance.publishTip(
          title: titleBn,
          content: bodyBn,
          titleEn: titleEn,
          bodyEn: bodyEn,
          category: _category,
          author: author.isEmpty ? _defaultAuthor : author,
          dateIso: todayIso,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseTipsException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final en = context.isEnglish;
    final busy = _saving || _translating;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing
                    ? context.tr(
                        'অ্যাডমিন টিপস সম্পাদনা',
                        'Edit Extra Tip',
                      )
                    : context.tr(
                        'নতুন অ্যাডমিন টিপস প্রকাশ',
                        'Publish Extra Tip',
                      ),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: AppConstants.publicTipCategories.map((cat) {
                  return ChoiceChip(
                    label: Text(AppText.categoryLabel(cat, isEnglish: en)),
                    selected: _category == cat,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleBnCtrl,
                enabled: !busy,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'শিরোনাম (বাংলা) *',
                    'Title (Bengali / title_bn) *',
                  ),
                  hintText: 'যেমন: গোসলের পরপরই ময়েশ্চারাইজার লাগান',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyBnCtrl,
                enabled: !busy,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'বিস্তারিত (বাংলা) *',
                    'Details (Bengali / body_bn) *',
                  ),
                  hintText: 'সাধারণ ও নিরাপদ পরিচর্যার পরামর্শ লিখুন...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy ? null : _translateToEn,
                icon: _translating
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.primary,
                        ),
                      )
                    : const Icon(Icons.translate_rounded, size: 18),
                label: Text(
                  _translating
                      ? context.tr('অনুবাদ হচ্ছে...', 'Translating...')
                      : 'Translate to EN',
                ),
              ),
              if (_translateNote != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: p.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 16, color: p.primaryDark),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _translateNote!,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textPrimary,
                            height: 1.48,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _titleEnCtrl,
                enabled: !busy,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title (English / title_en)',
                  hintText: 'Optional draft English title',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyEnCtrl,
                enabled: !busy,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Details (English / body_en)',
                  hintText: 'Optional draft English body (falls back to Bengali if empty)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _authorCtrl,
                enabled: !busy,
                decoration: InputDecoration(
                  labelText: context.tr('লেখক / উৎস', 'Author / Source'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.danger,
                    fontWeight: FontWeight.w600,
                    height: 1.48,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: busy ? null : _save,
                icon: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.onPrimary,
                        ),
                      )
                    : Icon(_isEditing ? Icons.save_outlined : Icons.publish),
                label: Text(
                  _isEditing
                      ? context.tr('আপডেট প্রকাশ করুন', 'Save & Update Tip')
                      : context.tr(
                          'বাড়তি টিপসে প্রকাশ করুন',
                          'Publish Extra Tip',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
