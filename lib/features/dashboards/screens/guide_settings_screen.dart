// Guide listing settings — specialization, rate, bio and availability.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/comfy_design.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/comfy_page.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../models/guide_model.dart';
import '../../../state/service_providers.dart';

class GuideSettingsScreen extends ConsumerStatefulWidget {
  const GuideSettingsScreen({super.key});

  @override
  ConsumerState<GuideSettingsScreen> createState() =>
      _GuideSettingsScreenState();
}

class _GuideSettingsScreenState extends ConsumerState<GuideSettingsScreen> {
  Guide? _profile;
  bool _loading = true;
  bool _saving = false;

  final _name = TextEditingController();
  final _specialization = TextEditingController();
  final _dailyRate = TextEditingController();
  final _experience = TextEditingController();
  final _bio = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  final _languages = TextEditingController();
  bool _available = true;

  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _specialization,
      _dailyRate,
      _experience,
      _bio,
      _location,
      _phone,
      _languages,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final profile = await ref.read(guideServiceProvider).getMyGuideProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _loading = false;
      if (profile != null) {
        _name.text = profile.name;
        _specialization.text = profile.specialization;
        _dailyRate.text = profile.dailyRate.toStringAsFixed(0);
        _experience.text = '${profile.experience}';
        _bio.text = profile.bio ?? '';
        _location.text = profile.location ?? '';
        _phone.text = profile.phone ?? '';
        _languages.text = profile.languages.join(', ');
        _available = profile.isAvailable;
      }
    });
  }

  Future<void> _save() async {
    final profile = _profile;
    if (profile == null || _saving) return;

    final name = _name.text.trim();
    final specialization = _specialization.text.trim();
    final rate = double.tryParse(_dailyRate.text.trim());
    final experience = int.tryParse(_experience.text.trim());

    setState(() {
      _error = name.length < 2
          ? 'Enter your display name'
          : specialization.isEmpty
          ? 'Enter your specialization'
          : rate == null || rate <= 0
          ? 'Enter a valid daily rate'
          : experience == null || experience < 0
          ? 'Enter valid years of experience'
          : null;
    });
    if (_error != null) return;

    setState(() => _saving = true);
    final updated = await ref.read(guideServiceProvider).updateGuide(
      profile.id,
      {
        'name': name,
        'specialization': specialization,
        'daily_rate': rate,
        'experience': experience,
        'bio': _bio.text.trim(),
        'location': _location.text.trim(),
        'phone': _phone.text.trim(),
        'languages': _languages.text
            .split(',')
            .map((language) => language.trim())
            .where((language) => language.isNotEmpty)
            .toList(),
        'is_available': _available,
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (updated == null) {
      showCgToast(context, 'Could not save your guide settings.');
      return;
    }
    setState(() => _profile = updated);
    showCgToast(context, 'Guide profile updated.');
  }

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    return CgPageScaffold(
      child: Column(
        children: [
          CgPageTitle(
            title: 'Guide settings',
            subtitle: 'Your public listing and availability',
            onBack: () => goBack(context),
          ),
          if (_loading)
            const Expanded(child: CgLoadingState())
          else if (_profile == null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: CgCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No guide listing yet',
                        style: CgType.t16.copyWith(color: c.text),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your account does not have a guide profile. Contact '
                        'an administrator to create one, then come back here '
                        'to edit it.',
                        style: CgType.b14.copyWith(color: c.text2),
                      ),
                      const SizedBox(height: 16),
                      CgOutlineButton(
                        width: double.infinity,
                        onTap: () => goBack(context),
                        child: const Text('Back to dashboard'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  CgCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Available for tours',
                                style: CgType.t16.copyWith(color: c.text),
                              ),
                              Text(
                                _available
                                    ? 'Tourists can book you right now'
                                    : 'New bookings are paused',
                                style: CgType.l12.copyWith(color: c.text2),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          key: const Key('guide-settings-availability'),
                          value: _available,
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _available = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CgTextField(
                    key: const Key('guide-name'),
                    label: 'Display name',
                    controller: _name,
                    icon: Icons.badge_outlined,
                    hint: 'Your public name',
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 14),
                  CgTextField(
                    key: const Key('guide-specialization'),
                    label: 'Specialization',
                    controller: _specialization,
                    icon: Icons.explore_outlined,
                    hint: 'e.g. Tea Garden Tours',
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: CgTextField(
                          key: const Key('guide-daily-rate'),
                          label: 'Daily rate (৳)',
                          controller: _dailyRate,
                          icon: Icons.payments_outlined,
                          hint: '2000',
                          keyboardType: TextInputType.number,
                          enabled: !_saving,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CgTextField(
                          key: const Key('guide-experience'),
                          label: 'Experience (years)',
                          controller: _experience,
                          icon: Icons.timeline_rounded,
                          hint: '3',
                          keyboardType: TextInputType.number,
                          enabled: !_saving,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CgTextField(
                    key: const Key('guide-location'),
                    label: 'Location',
                    controller: _location,
                    icon: Icons.place_outlined,
                    hint: 'District, Division',
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 14),
                  CgTextField(
                    key: const Key('guide-phone'),
                    label: 'Contact phone',
                    controller: _phone,
                    icon: Icons.phone_outlined,
                    hint: '+880 1XXX-XXXXXX',
                    keyboardType: TextInputType.phone,
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 14),
                  CgTextField(
                    key: const Key('guide-languages'),
                    label: 'Languages',
                    controller: _languages,
                    icon: Icons.translate_rounded,
                    hint: 'Bengali, English',
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 14),
                  CgTextField(
                    key: const Key('guide-bio'),
                    label: 'About you',
                    controller: _bio,
                    icon: Icons.notes_rounded,
                    hint: 'What makes your tours special?',
                    maxLines: 4,
                    enabled: !_saving,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: CgType.l12.copyWith(
                        color: CgColorConstants.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  CgPillButton(
                    key: const Key('guide-save-settings'),
                    width: double.infinity,
                    loading: _saving,
                    onTap: _saving ? null : _save,
                    child: const Text('Save Guide Profile'),
                  ),
                  const SizedBox(height: 10),
                  CgOutlineButton(
                    key: const Key('guide-account-details'),
                    width: double.infinity,
                    onTap: _saving
                        ? null
                        : () => context.push('/profile/edit'),
                    child: const Text('Account details'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
