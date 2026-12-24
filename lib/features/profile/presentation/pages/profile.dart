import 'package:dropline/core/theme/app_theme.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:dropline/core/services/country_service.dart';
import 'package:dropline/core/router/app_router.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';

import '../../domain/entities/profile_details.dart';
import '../../domain/entities/profile_option.dart';
import '../../domain/entities/profile_update.dart';
import '../../domain/entities/saved_profile.dart';
import '../../domain/repositories/profile_cache.dart';
import '../../domain/usecases/get_user_profile.dart';
import '../../domain/usecases/load_profile_options.dart';
import '../../domain/usecases/update_user_profile.dart';
import '../bloc/profilebloc.dart';
import '../bloc/profileevent.dart';
import '../bloc/profilestate.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';

import 'package:dropline/core/theme/appcolors.dart';
import 'package:go_router/go_router.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}


class _MyProfilePageState extends State<MyProfilePage> {
  ProfileOption? _country;
  bool _workCountryIsDefault = true;
  ProfileOption? _jobTitle;
  String _kinPhoneCountryCode = 'GB';
  String _kinDialCode = '+44';
  String _healthSupport = '';
  late final Future<void> _healthSupportLoad;
  bool _openingHealthSupport = false;
  late final Profilebloc _profileBloc;
  bool _profileLoadFailed = false;

  static const _healthSupportChoices = [
    'Request a private conversation',
    'No additional support needed',
    'Prefer not to say',
  ];

  final _kinNameController = TextEditingController();
  final _kinPhoneController = TextEditingController();
  final _kinRelationshipController = TextEditingController();

  bool _hasChanges = false;

  List<ProfileOption> _countries = const [];
  List<ProfileOption> _jobs = const [];
  bool _loadingOptions = false;
  bool _optionsFailed = false;
  bool _saving = false;
  bool _isLoggingOut = false;
  ProfileDetails? _details;
  bool _restoring = true;
  String _profileUserId = '';
  ProfileOption? _savedAddressCountry;

  @override
  void initState() {
    super.initState();
    _setKinCountry(CountryService.countryCode);
    _profileBloc = Profilebloc(getUserProfile: sl<GetUserProfile>());
    _healthSupportLoad = _restoreProfile();
    _loadOptions();
  }

  Future<void> _restoreProfile() async {
    try {
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (!mounted) return;
      _profileUserId = userId;
      SavedProfile? cached;
      try {
        cached = await sl<ProfileCache>().read(userId);
      } catch (error) {
        debugPrint('Profile cache read failed (${error.runtimeType}).');
      }
      if (!mounted) return;
      if (cached != null) {
        final update = cached.update;
        setState(() {
          _details = update.details;
          _country = _savedOption(update.countryId, cached!.countryName);
          _workCountryIsDefault = _country == null;
          _jobTitle = _savedOption(update.jobTradeId, cached.jobTradeName);
          _savedAddressCountry = _savedOption(
            update.details.addressCountryId,
            cached.addressCountryName,
          );
          _kinNameController.text = update.kinName;
          _kinRelationshipController.text = update.kinRelationship;
          _restoreKinPhone(update.kinPhoneNumber);
          _healthSupport = update.healthSupport;
        });
      }
      await _loadServerProfile();
    } catch (error) {
      debugPrint('Profile load failed (${error.runtimeType}).');
      if (mounted) setState(() => _profileLoadFailed = true);
    } finally {
      if (mounted) setState(() {
        _applyDefaultWorkCountry();
        _restoring = false;
      });
    }
  }

  Future<void> _loadServerProfile() async {
    if (!mounted || _profileUserId.isEmpty) {
      if (mounted) setState(() => _profileLoadFailed = true);
      return;
    }
    setState(() {
      _restoring = true;
      _profileLoadFailed = false;
    });
    final result = _profileBloc.stream.firstWhere(
      (state) =>
          state.status == Profilestatus.success ||
          state.status == Profilestatus.failure,
    );
    _profileBloc.add(GetMyProfileEvent(userId: _profileUserId));
    final state = await result;
    if (!mounted) return;
    final profile = state.userProfile;
    if (state.status != Profilestatus.success || profile == null) {
      setState(() => _profileLoadFailed = true);
      return;
    }
    final previous = _details;
    setState(() {
      _details = ProfileDetails(
        fullName: profile.name,
        contactNumber: profile.phone,
        countrycode: profile.countrycode ?? previous?.countrycode ?? '',
        email: profile.email,
        userType: profile.userType,
        languageId: profile.languageId ?? previous?.languageId ?? '',
        addressLine1: profile.addressLine1 ?? previous?.addressLine1 ?? '',
        addressLine2: profile.addressLine2 ?? previous?.addressLine2 ?? '',
        townCity: profile.townCity ?? previous?.townCity ?? '',
        stateCountryRegion:
            profile.region ?? previous?.stateCountryRegion ?? '',
        postcodeZipcode: profile.postcode ?? previous?.postcodeZipcode ?? '',
        addressCountryId:
            profile.addressCountryId ?? previous?.addressCountryId ?? '',
        photoPath: previous?.photoPath ?? '',
      );
      if (profile.countryId != null) {
        _country = _savedOption(profile.countryId!, profile.country);
        _workCountryIsDefault = _country == null;
      }
      _applyDefaultWorkCountry();
      if (profile.jobTradeId != null) {
        _jobTitle = _savedOption(profile.jobTradeId!, profile.jobTrade);
      }
      if (profile.addressCountryId != null) {
        _savedAddressCountry = _savedOption(
          profile.addressCountryId!,
          profile.addressCountryName ?? '',
        );
      }
      _kinNameController.text = profile.kinName;
      _kinRelationshipController.text = profile.kinRelationship;
      _restoreKinPhone(profile.kinPhone);
      _healthSupport = profile.healthSupport ?? _healthSupport;
    });
  }

  Future<void> _retryProfile() async {
    if (_restoring || _hasChanges) return;
    try {
      await _loadServerProfile();
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  ProfileOption? _savedOption(String id, String name) =>
      id.isEmpty ? null : ProfileOption(id: id, name: name.isEmpty ? id : name);

  CountryCode get _defaultWorkCountry {
    final savedCode = _details?.countrycode.trim() ?? '';
    final savedCountry = savedCode.startsWith('+')
        ? CountryCode.tryFromDialCode(savedCode)
        : CountryService.countryForCode(savedCode);
    return savedCountry ??
        CountryService.countryForCode(CountryService.countryCode) ??
        CountryCode.fromCountryCode('GB');
  }

  String? get _workCountryCode =>
      CountryService.codeForCountryName(_country?.name ?? '') ??
      _defaultWorkCountry.code;

  void _applyDefaultWorkCountry() {
    if (_workCountryIsDefault) _country = null;
    final selected = _country;
    if (selected != null) {
      for (final country in _countries) {
        if (country.id == selected.id) {
          _country = country;
          return;
        }
      }
      return;
    }
    final code = _defaultWorkCountry.code?.toUpperCase();
    if (code == null) return;
    for (final country in _countries) {
      if (CountryService.codeForCountryName(country.name) == code) {
        _country = country;
        return;
      }
    }
  }

  void _setKinCountry(String? code) {
    final country = CountryService.countryForCode(code);
    if (country == null) return;
    _kinPhoneCountryCode = country.code ?? _kinPhoneCountryCode;
    _kinDialCode = country.dialCode ?? _kinDialCode;
  }

  void _restoreKinPhone(String value) {
    final phone = value.trim();
    if (phone.startsWith('+')) {
      final dialCodes = codes.map((entry) => entry['dial_code'] ?? '')
          .where((code) => code.isNotEmpty).toSet().toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final dialCode in dialCodes) {
        if (phone.startsWith(dialCode)) {
          _setKinCountry(CountryCode.tryFromDialCode(dialCode)?.code);
          _kinPhoneController.text = phone.substring(dialCode.length).trimLeft();
          return;
        }
      }
    }
    _setKinCountry(_workCountryCode);
    _kinPhoneController.text = value;
  }

  List<ProfileOption> get _addressCountries {
    final saved = _savedAddressCountry;
    if (saved == null || _countries.any((option) => option.id == saved.id)) {
      return _countries;
    }
    return [..._countries, saved];
  }

  Future<void> _loadOptions() async {
    if (_loadingOptions) return;
    setState(() {
      _loadingOptions = true;
      _optionsFailed = false;
    });
    try {
      final useCase = sl<LoadProfileOptions>();
      final results = await Future.wait([
        useCase.countries(),
        useCase.jobTrades(),
      ]);
      if (!mounted) return;
      setState(() {
        _countries = results[0];
        _jobs = results[1];
        _applyDefaultWorkCountry();
      });
    } catch (error) {
      debugPrint('Profile options request failed (${error.runtimeType}).');
      if (mounted) setState(() => _optionsFailed = true);
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  @override
  void dispose() {
    _profileBloc.close();
    _kinNameController.dispose();
    _kinPhoneController.dispose();
    _kinRelationshipController.dispose();
    super.dispose();
  }

  void _markChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  Future<void> _showSelectionSheet({
    required String title,
    required List<ProfileOption> options,
    required ProfileOption? selected,
    required ValueChanged<ProfileOption> onSelected,
    bool searchCountries = false,
  }) async {
    if (_loadingOptions) return;
    if (_optionsFailed) {
      await _loadOptions();
      if (!mounted || _optionsFailed) return;
      options = searchCountries ? _countries : _jobs;
    }
    var matches = options;
    var searching = false;
    var searchFailed = false;
    var searchVersion = 0;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.appColors.sheetBackground,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    height: 5,
                    width: 48,
                    decoration: BoxDecoration(
                      color: context.appColors.sheetHandle,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  title,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                if (searchCountries)
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search countries',
                      prefixIcon: Icon(Icons.search),
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: (value) async {
                      final version = ++searchVersion;
                      final query = value.trim();
                      setSheetState(() {
                        searching = query.isNotEmpty;
                        searchFailed = false;
                        if (query.isEmpty) matches = options;
                      });
                      if (query.isEmpty) return;
                      await Future<void>.delayed(
                        const Duration(milliseconds: 300),
                      );
                      if (!context.mounted || version != searchVersion) return;
                      try {
                        final countries = await sl<LoadProfileOptions>()
                            .countries(countryName: query);
                        if (!context.mounted || version != searchVersion) {
                          return;
                        }
                        setSheetState(() {
                          matches = countries;
                          searching = false;
                        });
                      } catch (_) {
                        if (!context.mounted || version != searchVersion) {
                          return;
                        }
                        setSheetState(() {
                          searchFailed = true;
                          searching = false;
                        });
                      }
                    },
                  ),
                if (searching) const LinearProgressIndicator(),
                if (searchFailed) const Text('Unable to search countries.'),
                if (!searching && !searchFailed && matches.isEmpty)
                  const Text('No options found.'),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final option = matches[index];
                      final isSelected = selected?.id == option.id;

                      return Material(
                        color: context.appColors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () {
                            onSelected(option);
                            Navigator.pop(sheetContext);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? context.appColors.primary
                                    : context.appColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    option.name,
                                    style: TextStyle(
                                      color: context.appColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: context.appColors.primary,
                                    size: 21,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDetailsSheet({
    required String title,
    required List<Widget> fields,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.appColors.sheetBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 100,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    height: 5,
                    width: 48,
                    decoration: BoxDecoration(
                      color: context.appColors.sheetHandle,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  title,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 20),
                ...fields,
                const SizedBox(height: 16),
                SizedBox(
                  height: 49,
                  child: ElevatedButton(
                    onPressed: () {
                      _markChanged();
                      Navigator.pop(sheetContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.appColors.buttonPrimary,
                      foregroundColor: context.appColors.buttonText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _inputField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    Widget? prefixIcon,
    bool autofocus = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        keyboardType: keyboardType,
        onChanged: (_) => _markChanged(),
        style: TextStyle(
          color: context.appColors.textPrimary,
          fontSize: 14,
        ),
        cursorColor: context.appColors.primary,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: prefixIcon,
          labelStyle: TextStyle(
            color: context.appColors.textSecondary,
          ),
          filled: true,
          fillColor: context.appColors.inputBackground,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: context.appColors.border,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: context.appColors.primary,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPersonalDetails() async {
    if (_loadingOptions && _details == null) return;
    if (_optionsFailed && _details == null) {
      await _loadOptions();
      if (!mounted || _optionsFailed) return;
    }
    try {
      final login = await sl<SecureStorage>().readLoginResponse();
      if (!mounted) return;
      final user = login?.result.firstOrNull;
      final result = await context.push<ProfileDetails>(
        AppRouter.personalDetails,
        extra: (
          details:
              _details ??
              ProfileDetails(
                fullName: user?.name ?? '',
                contactNumber: user?.mobileNo ?? '',
                email: user?.email ?? '',
                addressLine1: user?.address ?? '',
              ),
          countries: _addressCountries,
          workCountryCode: _workCountryCode,
        ),
      );
      if (!mounted || result == null) return;
      setState(() {
        _details = result;
        _applyDefaultWorkCountry();
        _hasChanges = true;
      });
    } catch (_) {
      if (mounted) _showMessage('Unable to open personal details.');
    }
  }

  void _openNextOfKin() {
    _showDetailsSheet(
      title: 'Next of kin',
      fields: [
        _inputField('Full name', _kinNameController, autofocus: true),
        _inputField('Relationship', _kinRelationshipController),
        _inputField(
          'Phone number',
          _kinPhoneController,
          keyboardType: TextInputType.phone,
          prefixIcon: CountryCodePicker(
            initialSelection: _kinPhoneCountryCode,
            favorite: const ['GB', 'IN', 'US'],
            showDropDownButton: true,
            flagWidth: 22,
            padding: const EdgeInsets.only(left: 8),
            textStyle: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
            ),
            dialogBackgroundColor: context.appColors.surface,
            dialogTextStyle: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
            ),
            searchStyle: TextStyle(
              color: context.appColors.textPrimary,
            ),
            headerTextStyle: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
            closeIcon: Icon(
              Icons.close,
              color: context.appColors.textPrimary,
            ),
            searchDecoration: InputDecoration(
              hintText: 'Search country or code',
              hintStyle: TextStyle(color: context.appColors.textSecondary),
              prefixIcon: Icon(
                Icons.search,
                color: context.appColors.textPrimary,
              ),
            ),
            onChanged: (country) {
              final code = country.code;
              if (code == null || code == _kinPhoneCountryCode) return;
              setState(() {
                _kinPhoneCountryCode = code;
                _kinDialCode = country.dialCode ?? _kinDialCode;
                _hasChanges = true;
              });
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openHealthSupport() async {
    if (_openingHealthSupport) return;
    _openingHealthSupport = true;
    await _healthSupportLoad;
    _openingHealthSupport = false;
    if (!mounted || _saving) return;
    var selection = _healthSupport;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.appColors.sheetBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final foreground = context.appColors.textPrimary;
          final muted = context.appColors.textSecondary;
          final border = context.appColors.border;
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Health & support',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('Private', style: TextStyle(color: muted)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Would you like to discuss support for working safely?',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RadioGroup<String>(
                    groupValue: selection,
                    onChanged: (value) {
                      if (value != null) setSheetState(() => selection = value);
                    },
                    child: Column(
                      children: [
                        for (final choice in _healthSupportChoices)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: context.appColors.cardBackground,
                              shape: RoundedRectangleBorder(
                                side: BorderSide(color: border),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: RadioListTile<String>(
                                value: choice,
                                activeColor: context.appColors.primary,
                                title: Text(
                                  choice,
                                  style: TextStyle(color: foreground),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You can discuss relevant health concerns privately.',
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Private by default. Share a saved preference on My card only if you choose.',
                      style: TextStyle(color: muted),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: selection.isEmpty
                        ? null
                        : () => Navigator.pop(sheetContext, selection),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || result == null || result == _healthSupport) return;
    setState(() {
      _healthSupport = result;
      _hasChanges = true;
    });
  }

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }
    setState(() => _isLoggingOut = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: context.appColors.cardBackground,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: context.appColors.cardBorder),
          ),
          titleTextStyle: Theme.of(dialogContext).textTheme.titleLarge
              ?.copyWith(
                color: context.appColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
          contentTextStyle: Theme.of(dialogContext).textTheme.bodyMedium
              ?.copyWith(color: context.appColors.textSecondary),
          title: const Text('Log out?'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.appColors.textSecondary,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.appColors.buttonPrimary,
                foregroundColor: context.appColors.buttonText,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Log out'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;

      final storage = sl<SecureStorage>();
      await storage.clearPunchInResult();
      await storage.clearLoginResponse();
      if (!mounted) return;
      context.go(AppRouter.login);
    } catch (_) {
      if (mounted) _showMessage('Unable to log out. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveChanges() async {
    if (!_hasChanges || _saving || _restoring) return;
    final details = _details;
    if (details == null) {
      _showMessage('Complete your personal details first.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _healthSupportLoad;
      if (!mounted) return;
      final userId = (await sl<SecureStorage>().getUserId()).trim();
      if (userId != _profileUserId) {
        throw StateError('Your sign-in changed. Reopen Profile before saving.');
      }
      final addressCountry = _addressCountries
          .where((option) => option.id == details.addressCountryId)
          .firstOrNull;
      final result = await sl<UpdateUserProfile>()(
        SavedProfile(
          update: ProfileUpdate(
            userId: userId,
            details: details,
            countryId: _country?.id ?? '',
            kinName: _kinNameController.text.trim(),
            kinRelationship: _kinRelationshipController.text.trim(),
            kinPhoneNumber: _kinPhoneController.text.trim().isEmpty
                ? ''
                : _kinPhoneController.text.trim().startsWith('+')
                    ? _kinPhoneController.text.trim()
                    : '$_kinDialCode${_kinPhoneController.text.trim()}',
            jobTradeId: _jobTitle?.id ?? '',
            healthSupport: _healthSupport,
          ),
          countryName: _country?.name ?? '',
          jobTradeName: _jobTitle?.name ?? '',
          addressCountryName: addressCountry?.name ?? '',
        ),
      );
      if (!mounted) return;
      setState(() {
        _hasChanges = false;
        _savedAddressCountry = addressCountry;
      });
      if (!result.cached) {
        _showMessage('Could not save the local copy.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message.toString());
    } catch (error) {
      debugPrint('Profile update failed (${error.runtimeType}).');
      if (mounted) _showMessage('Unable to save your profile. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: CustomAppBar(
        title: 'Profile',
        showBackButton: true,
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: _isLoggingOut ? null : _logout,
            icon: Icon(
              Icons.logout_outlined,
              color: context.appColors.textSecondary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              if (_loadingOptions || _restoring)
                                const LinearProgressIndicator(),
                              if (_profileLoadFailed)
                                TextButton(
                                  onPressed: _hasChanges ? null : _retryProfile,
                                  child: const Text(
                                    'Unable to load profile. Retry',
                                  ),
                                ),
                              if (_optionsFailed)
                                TextButton(
                                  onPressed: _loadOptions,
                                  child: const Text(
                                    'Unable to load countries or trades. Retry',
                                  ),
                                ),
                              _profileCard(
                                title: 'Country of Work',
                                subtitle: _country != null
                                    ? (CountryService.codeForCountryName(
                                                _country!.name,
                                              ) ==
                                              'IN'
                                          ? 'India'
                                          : _country!.name)
                                    : (_defaultWorkCountry.code == 'IN'
                                          ? 'India'
                                          : _defaultWorkCountry.name ??
                                                'Choose where you will be working.'),
                                icon: Icons.keyboard_arrow_down_rounded,
                                onTap: () => _showSelectionSheet(
                                  title: 'Country of Work',
                                  options: _countries,
                                  selected: _country,
                                  searchCountries: true,
                                  onSelected: (value) {
                                    setState(() {
                                      _country = value;
                                      _workCountryIsDefault = false;
                                      if (_kinPhoneController.text.trim().isEmpty) {
                                        _setKinCountry(CountryService.codeForCountryName(value.name));
                                      }
                                      _hasChanges = true;
                                    });
                                  },
                                ),
                              ),

                              const SizedBox(height: 12),

                              _profileCard(
                                title: 'Personal details',
                                subtitle:
                                    _details?.fullName ??
                                    'Name, contact and address',
                                icon: Icons.chevron_right_rounded,
                                onTap: _openPersonalDetails,
                              ),

                              const SizedBox(height: 12),

                              _profileCard(
                                title: 'Next of kin',
                                subtitle: 'Name, relationship and phone',
                                icon: Icons.keyboard_arrow_down_rounded,
                                onTap: _openNextOfKin,
                              ),

                              const SizedBox(height: 12),

                              _profileCard(
                                title: 'Health & support',
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_outline_rounded,
                                      size: 15,
                                      color: context.mutedColor(
                                        AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Private',
                                      style: TextStyle(
                                        color: context.mutedColor(
                                          AppColors.textSecondary,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: _openHealthSupport,
                              ),

                              const SizedBox(height: 98),

                              _profileCard(
                                title: 'Job title / trade',
                                subtitle: _jobTitle?.name ?? 'Select your role',
                                icon: Icons.keyboard_arrow_down_rounded,
                                // icon: Icons.chevron_right_rounded,
                                onTap: () => _showSelectionSheet(
                                  title: 'Job title / trade',
                                  options: _jobs,
                                  selected: _jobTitle,
                                  onSelected: (value) {
                                    setState(() {
                                      _jobTitle = value;
                                      _hasChanges = true;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _hasChanges && !_saving && !_restoring
                              ? _saveChanges
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.appColors.buttonPrimary,
                            foregroundColor: context.appColors.buttonText,
                            disabledBackgroundColor: context.appColors.disabledButton,
                            disabledForegroundColor: context.appColors.disabledText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _saving ? 'Saving…' : 'Save changes',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _profileCard({
    required String title,
    String? subtitle,
    IconData? icon,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.appColors.cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _saving || _restoring ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.appColors.border,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (trailing != null)
                trailing
              else if (icon != null)
                Icon(
                  icon,
                  color: context.appColors.textPrimary,
                  size: 21,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
