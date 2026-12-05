import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../services/profile_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';
import 'choose_handle_screen.dart';

/// Allows updating emoji avatar, bio, college info, and interests in English.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user, this.profileService});

  final AppUser user;
  final ProfileService? profileService;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileService _profileService;
  final SocialService _socialService = const SocialService();
  late final TextEditingController _nameController;
  late final TextEditingController _collegeController;
  late final TextEditingController _branchController;
  late final TextEditingController _bioController;
  late final TextEditingController _emailController;

  String? _handle;
  DateTime? _handleChangedAt;
  late bool _requireFollowApproval;
  late String _selectedEmoji;
  late String _selectedYear;
  late String _selectedGender;
  String? _avatarUrl;
  late List<String> _selectedInterests;
  bool _showMaxInterestsHint = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? const ProfileService();
    _nameController = TextEditingController(text: widget.user.name);
    _collegeController = TextEditingController(text: widget.user.college);
    _branchController = TextEditingController(text: widget.user.branch ?? '');
    _bioController = TextEditingController(text: widget.user.bio);
    _emailController = TextEditingController(text: widget.user.email);
    _handle = widget.user.handle;
    _handleChangedAt = widget.user.handleChangedAt;
    _requireFollowApproval = widget.user.requireFollowApproval;
    _selectedEmoji = widget.user.emojiAvatar;
    _avatarUrl = widget.user.avatarUrl;
    final years = _profileService.availableYears;
    _selectedYear = years.contains(widget.user.year)
        ? widget.user.year
        : years.first;
    final rawGender = widget.user.gender?.trim() ?? '';
    const allowedGenders = [
      'Female',
      'Male',
      'Other',
      AppStrings.preferNotToSay,
    ];
    _selectedGender = allowedGenders.contains(rawGender)
        ? rawGender
        : AppStrings.preferNotToSay;
    _selectedInterests = List<String>.from(widget.user.interests);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _collegeController.dispose();
    _branchController.dispose();
    _bioController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _openChangeHandle() async {
    final baseUser = widget.user.copyWith(
      handle: _handle,
      handleChangedAt: _handleChangedAt,
      requireFollowApproval: _requireFollowApproval,
    );
    final updated = await Navigator.of(context).push<AppUser>(
      MaterialPageRoute<AppUser>(
        builder: (_) => ChooseHandleScreen(
          user: baseUser,
          isEditing: true,
          socialService: _socialService,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _handle = updated.handle;
        _handleChangedAt = updated.handleChangedAt;
      });
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 78,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() => _isUploadingPhoto = true);
      final uploadedUrl = await _profileService.uploadAvatar(bytes);
      if (!mounted) return;
      setState(() {
        _avatarUrl = uploadedUrl;
        _isUploadingPhoto = false;
      });
      showAppSnackBar(context, AppStrings.photoUpdatedToast);
    } on PlatformException {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      showAppSnackBar(context, AppStrings.photoPickerError, isError: true);
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      showAppSnackBar(context, AppStrings.photoPickerError, isError: true);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.profileUpdateError,
        ),
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      showAppSnackBar(context, AppStrings.photoPickerError, isError: true);
    }
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(14),
          child: GlassContainer(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            blurSigma: 20,
            tintOpacity: 0.92,
            borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.profilePhotoLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: Icon(
                      Icons.photo_library_rounded,
                      color: context.accentColor,
                    ),
                    title: const Text(AppStrings.pickFromGalleryLabel),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pickPhoto(ImageSource.gallery);
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.photo_camera_rounded,
                      color: context.accentColor,
                    ),
                    title: const Text(AppStrings.takePhotoLabel),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pickPhoto(ImageSource.camera);
                    },
                  ),
                  if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                      title: const Text(
                        AppStrings.removePhotoLabel,
                        style: TextStyle(color: AppColors.error),
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        setState(() => _avatarUrl = null);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleInterest(String interest) {
    if (_selectedInterests.contains(interest)) {
      setState(() {
        _selectedInterests.remove(interest);
        _showMaxInterestsHint = false;
      });
      return;
    }

    if (_selectedInterests.length >= _profileService.maxInterests) {
      setState(() => _showMaxInterestsHint = true);
      return;
    }

    setState(() {
      _selectedInterests.add(interest);
      _showMaxInterestsHint = false;
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final branchText = _branchController.text.trim();
      if (_requireFollowApproval != widget.user.requireFollowApproval) {
        await _socialService.setFollowApproval(_requireFollowApproval);
      }
      final updated = widget.user.copyWith(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        college: _collegeController.text.trim(),
        branch: branchText.isEmpty ? null : branchText,
        year: _selectedYear,
        gender: _selectedGender == AppStrings.preferNotToSay
            ? null
            : _selectedGender,
        clearGender: _selectedGender == AppStrings.preferNotToSay,
        bio: _bioController.text.trim(),
        emojiAvatar: _selectedEmoji,
        avatarUrl: _avatarUrl,
        clearAvatarUrl: _avatarUrl == null,
        handle: _handle,
        handleChangedAt: _handleChangedAt,
        requireFollowApproval: _requireFollowApproval,
        interests: List<String>.unmodifiable(_selectedInterests),
      );
      final saved = await _profileService.updateProfile(updated);
      if (!mounted) return;

      final toastMsg = SupabaseProfileService.lastEmailConfirmationPending
          ? AppStrings.emailConfirmationPendingToast
          : SupabaseProfileService.lastAvatarSavedLocallyOnly
          ? AppStrings.avatarColumnPendingToast
          : AppStrings.profileUpdatedToast;
      showAppSnackBar(context, toastMsg);
      Navigator.of(context).pop(saved);
    } on AuthException catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        error.message.trim().isNotEmpty
            ? error.message.trim()
            : AppStrings.profileUpdateError,
        isError: true,
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.profileUpdateError,
        ),
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.profileUpdateError,
        isError: true,
        onRetry: _handleSave,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final maxInterests = _profileService.maxInterests;

    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: const Text(AppStrings.editProfileRowTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ResponsiveCenter(
            maxWidth: 560,
            child: GlassContainer(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              blurSigma: 16,
              tintOpacity: 0.86,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Semantics(
                            button: true,
                            label: AppStrings.changePhotoLabel,
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _isUploadingPhoto
                                    ? null
                                    : _showPhotoOptions,
                                child: Stack(
                                  children: [
                                    _isUploadingPhoto
                                        ? const SizedBox(
                                            width: 98,
                                            height: 98,
                                            child: Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                          )
                                        : AvatarBadge(
                                            emoji: _selectedEmoji,
                                            avatarUrl: _avatarUrl,
                                            size: 92,
                                            emojiSize: 42,
                                            backgroundColor:
                                                context.surfaceColor,
                                            showGradientRing: true,
                                            ringPadding: 3.5,
                                          ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: context.inkBg,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: context.surfaceColor,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.camera_alt_rounded,
                                          color: context.onInkFg,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: _isUploadingPhoto
                                ? null
                                : _showPhotoOptions,
                            icon: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 16,
                            ),
                            label: const Text(AppStrings.changePhotoLabel),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 260.ms),
                    const SizedBox(height: 18),
                    Text(AppStrings.pickYourVibe, style: textTheme.titleMedium),
                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: _profileService.availableEmojis.map((emoji) {
                        final isSelected = _selectedEmoji == emoji;
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: 'Avatar $emoji',
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedEmoji = emoji),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? context.chipTintBg
                                    : context.mutedSurface,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMedium,
                                ),
                                border: isSelected
                                    ? Border.all(
                                        color: context.accentColor.withValues(
                                          alpha: 0.6,
                                        ),
                                      )
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: context.accentColor.withValues(
                                            alpha: 0.25,
                                          ),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 23),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    AppTextField(
                      controller: _nameController,
                      hintText: AppStrings.fullNameHint,
                      labelText: AppStrings.fullNameHint,
                      prefixIcon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) {
                          return AppStrings.nameEmptyError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    AppTextField(
                      controller: _branchController,
                      hintText: 'e.g. Computer Science',
                      labelText: 'Branch / Department',
                      prefixIcon: Icons.code_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),

                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                        onTap: _openChangeHandle,
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.alternate_email_rounded,
                                color: context.accentColor,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Bunkkerrs ID',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: context.secondaryText,
                                      ),
                                    ),
                                    Text(
                                      _handle != null && _handle!.isNotEmpty
                                          ? '@$_handle'
                                          : 'Set your unique @handle',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                _handle != null ? 'Change' : 'Set ID',
                                style: textTheme.bodySmall?.copyWith(
                                  color: context.accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    AppTextField(
                      controller: _collegeController,
                      hintText: AppStrings.collegeNameHint,
                      labelText: AppStrings.collegeNameHint,
                      prefixIcon: Icons.school_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) {
                          return AppStrings.collegeEmptyError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: _selectedYear,
                      isExpanded: true,
                      dropdownColor: context.surfaceColor,
                      iconEnabledColor: context.secondaryText,
                      style: textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: AppStrings.yearHint,
                        prefixIcon: Icon(
                          Icons.calendar_today_outlined,
                          color: context.secondaryText,
                          size: 20,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                      items: _profileService.availableYears
                          .map(
                            (year) => DropdownMenuItem<String>(
                              value: year,
                              child: Text(AppStrings.formatAcademicYear(year)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedYear = value);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    AppTextField(
                      controller: _bioController,
                      hintText: AppStrings.bioHint,
                      labelText: AppStrings.bioLabel,
                      prefixIcon: Icons.edit_note_rounded,
                      maxLength: 120,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.interestsLabel,
                            style: textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppStrings.interestsSelectedCount(
                            _selectedInterests.length,
                            maxInterests,
                          ),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _profileService.availableInterests.map((
                        interest,
                      ) {
                        final isSelected = _selectedInterests.contains(
                          interest,
                        );
                        return PillChip(
                          label: interest,
                          isSelected: isSelected,
                          onTap: () => _toggleInterest(interest),
                        );
                      }).toList(),
                    ),
                    if (_showMaxInterestsHint) ...[
                      const SizedBox(height: 8),
                      Text(
                        AppStrings.maxInterestsHint(maxInterests),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),

                    AppTextField(
                      controller: _emailController,
                      hintText: AppStrings.collegeEmailHint,
                      labelText: AppStrings.emailLabel,
                      prefixIcon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) return AppStrings.emailRequiredError;
                        if (!email.contains('@')) {
                          return AppStrings.emailInvalidError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      isExpanded: true,
                      dropdownColor: context.surfaceColor,
                      iconEnabledColor: context.secondaryText,
                      style: textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: AppStrings.genderLabel,
                        prefixIcon: Icon(
                          Icons.shield_outlined,
                          color: context.secondaryText,
                          size: 20,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                      items:
                          const [
                                'Female',
                                'Male',
                                'Other',
                                AppStrings.preferNotToSay,
                              ]
                              .map(
                                (g) => DropdownMenuItem<String>(
                                  value: g,
                                  child: Text(
                                    g,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedGender = value);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: SwitchListTile(
                        title: const Text('Approve followers manually'),
                        subtitle: const Text(
                          'Default ON. Review follow requests before accepting.',
                        ),
                        value: _requireFollowApproval,
                        onChanged: (val) =>
                            setState(() => _requireFollowApproval = val),
                      ),
                    ),
                    const SizedBox(height: 24),

                    GradientButton(
                      label: AppStrings.saveButton,
                      isLoading: _isSaving,
                      onPressed: _handleSave,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
