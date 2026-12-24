import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/services/country_service.dart';
import 'dart:io';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/profile_details.dart';
import '../../domain/entities/profile_option.dart';

class PersonalDetailsPage extends StatefulWidget {
  const PersonalDetailsPage({
    super.key,
    this.details = const ProfileDetails(),
    this.countries = const [],
    this.workCountryCode,
  });

  final ProfileDetails details;
  final List<ProfileOption> countries;
  final String? workCountryCode;

  @override
  State<PersonalDetailsPage> createState() => _PersonalDetailsPageState();
}

class _PersonalDetailsPageState extends State<PersonalDetailsPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  late final TextEditingController _phoneController = TextEditingController();
  late final TextEditingController _emailController = TextEditingController();
  final _userTypeController = TextEditingController();
  final _languageIdController = TextEditingController();

  late final TextEditingController _address1Controller =
      TextEditingController();
  late final TextEditingController _address2Controller =
      TextEditingController();
  late final TextEditingController _cityController = TextEditingController();
  late final TextEditingController _regionController = TextEditingController();
  late final TextEditingController _postalController = TextEditingController();
  String _phoneCountryCode = 'GB';
  String _addressCountry = '';
  String _photoPath = '';
  String? _dialCode;
  bool _addressExpanded = false;
  bool _hasChanges = false;

  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final details = widget.details;
    final fallbackCountry =
        CountryService.countryForCode(
          widget.workCountryCode ?? CountryService.countryCode,
        ) ??
        CountryCode.fromCountryCode('GB');
    final savedCode = details.countrycode.trim();
    final savedCountry = savedCode.startsWith('+')
        ? CountryCode.tryFromDialCode(savedCode)
        : CountryService.countryForCode(savedCode);
    final phoneCountry = savedCountry ?? fallbackCountry;
    _phoneCountryCode = phoneCountry.code ?? 'GB';
    _dialCode = phoneCountry.dialCode;
    _nameController.text = details.fullName;
    final savedPhone = details.contactNumber.trim();
    final savedDialCode = savedCountry?.dialCode ?? '';
    _phoneController.text =
        savedDialCode.isNotEmpty && savedPhone.startsWith(savedDialCode)
        ? savedPhone.substring(savedDialCode.length).trimLeft()
        : savedPhone;
    _emailController.text = details.email;
    _userTypeController.text = details.userType;
    _languageIdController.text = details.languageId;
    _address1Controller.text = details.addressLine1;
    _address2Controller.text = details.addressLine2;
    _cityController.text = details.townCity;
    _regionController.text = details.stateCountryRegion;
    _postalController.text = details.postcodeZipcode;
    _addressCountry = details.addressCountryId;
    if (_addressCountry.isEmpty) {
      final defaultCode = fallbackCountry.code;
      for (final country in widget.countries) {
        if (CountryService.codeForCountryName(country.name) == defaultCode) {
          _addressCountry = country.id;
          break;
        }
      }
    }
    _photoPath = details.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _userTypeController.dispose();
    _languageIdController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _regionController.dispose();
    _postalController.dispose();
    super.dispose();
  }

  void _markChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  // ===========================================
  // SELECT PROFILE PHOTO
  // ===========================================

  Future<void> _pickPhoto() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 900,
      );

      if (!mounted || image == null) return;

      setState(() {
        _photoPath = image.path;
        _hasChanges = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to select profile photo.')),
      );
    }
  }

  void _saveDetails() {
    final valid = _formKey.currentState?.validate() ?? false;

    if (!valid) {
      setState(() => _addressExpanded = true);
      return;
    }
    final phone = _phoneController.text.trim();
    Navigator.pop(
      context,
      ProfileDetails(
        fullName: _nameController.text.trim(),
        contactNumber: phone.startsWith('+')
            ? phone
            : '${_dialCode ?? ''}$phone',
        countrycode: _dialCode ?? '',
        email: _emailController.text.trim(),
        userType: _userTypeController.text.trim(),
        languageId: _languageIdController.text.trim(),
        addressLine1: _address1Controller.text.trim(),
        addressLine2: _address2Controller.text.trim(),
        townCity: _cityController.text.trim(),
        stateCountryRegion: _regionController.text.trim(),
        postcodeZipcode: _postalController.text.trim(),
        addressCountryId: _addressCountry,
        photoPath: _photoPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      resizeToAvoidBottomInset: true,
      appBar: const CustomAppBar(title: 'Personal details'),
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfilePhoto(),

                      const SizedBox(height: 25),

                      _buildInput(
                        label: 'Full name',
                        hint: 'Your full name',
                        controller: _nameController,
                        requiredField: true,
                        capitalized: true,
                      ),

                      _buildInput(
                        label: 'Contact number',
                        hint: 'Your contact number',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        validateLeadingZero: true,
                        prefixIcon: CountryCodePicker(
                          initialSelection: _phoneCountryCode,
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
                            hintStyle: TextStyle(
                              color: context.appColors.textSecondary,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: context.appColors.textPrimary,
                            ),
                          ),
                          onChanged: (country) {
                            final code = country.code;
                            if (code == null || code == _phoneCountryCode) {
                              return;
                            }
                            setState(() {
                              _phoneCountryCode = code;
                              _dialCode = country.dialCode;
                              _hasChanges = true;
                            });
                          },
                        ),
                        requiredField: true,
                      ),

                      _buildInput(
                        label: 'Email address (optional)',
                        hint: 'name@example.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validateEmail: true,
                      ),

                      _buildInput(
                        label: 'User type',
                        hint: 'Employer',
                        controller: _userTypeController,
                        requiredField: true,
                      ),

                      // _buildInput(
                      //   label: 'Preferred language ID',
                      //   hint: 'Enter your language ID',
                      //   controller: _languageIdController,
                      //   keyboardType: TextInputType.number,
                      //   requiredField: true,
                      // ),

                      // const SizedBox(height: 18),
                      _buildAddressSection(),
                    ],
                  ),
                ),
              ),

              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================
  // PROFILE PHOTO
  // ===========================================

  Widget _buildProfilePhoto() {
    return InkWell(
      onTap: _pickPhoto,
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          Container(
            height: 76,
            width: 76,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.appColors.surface,
              border: Border.all(color: context.appColors.border, width: 1.5),
            ),
            child: _photoPath.isNotEmpty
                ? Image.file(
                    File(_photoPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.person_outline_rounded,
                      color: context.appColors.iconColor,
                      size: 38,
                    ),
                  )
                : Icon(
                    Icons.person_outline_rounded,
                    color: context.appColors.iconColor,
                    size: 38,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Add photo (optional)',
              style: TextStyle(
                color: context.appColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // REUSABLE TEXT FIELD
  // ===========================================

  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = false,
    bool validateEmail = false,
    bool validateLeadingZero = false,
    bool capitalized = false,
    Widget? prefixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            autovalidateMode: validateLeadingZero
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            textCapitalization: capitalized
                ? TextCapitalization.words
                : TextCapitalization.none,
            onChanged: (_) => _markChanged(),
            cursorColor: context.appColors.primary,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
            ),
            validator: (value) {
              final text = (value ?? '').trim();

              if (requiredField && text.isEmpty) {
                return 'Please enter $label';
              }

              if (validateLeadingZero && text.startsWith('0')) {
                return 'Enter your mobile number without the leading 0.';
              }

              if (validateEmail && text.isNotEmpty) {
                final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                if (!emailRegex.hasMatch(text)) {
                  return 'Please enter a valid email address';
                }
              }

              return null;
            },
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: prefixIcon,
              hintStyle: TextStyle(
                color: context.appColors.hintText,
                fontSize: 13,
              ),
              filled: true,
              fillColor: context.appColors.inputBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: context.appColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: context.appColors.primary,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // REUSABLE DROPDOWN
  // ===========================================

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String value,
    required List<ProfileOption> options,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: options.any((option) => option.id == value)
                ? value
                : null,
            isExpanded: true,
            dropdownColor: context.appColors.surface,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: context.appColors.textSecondary,
            ),
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 14,
            ),
            hint: Text(
              hint,
              style: TextStyle(color: context.appColors.hintText, fontSize: 13),
            ),
            items: options.map((option) {
              return DropdownMenuItem<String>(
                value: option.id,
                child: Text(option.name),
              );
            }).toList(),
            onChanged: (selected) {
              if (selected != null) onChanged(selected);
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: context.appColors.inputBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: context.appColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: context.appColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // EXPANDABLE ADDRESS
  // ===========================================

  Widget _buildAddressSection() {
    return Container(
      decoration: BoxDecoration(
        color: context.appColors.cardBackground,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: context.appColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _addressExpanded = !_addressExpanded;
              });
            },
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Address',
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 200),
                    turns: _addressExpanded ? 0.5 : 0,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: context.appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_addressExpanded) ...[
            Divider(height: 1, color: context.appColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInput(
                    label: 'Address line 1',
                    hint: 'House number and street',
                    controller: _address1Controller,
                  ),
                  _buildInput(
                    label: 'Address line 2 (optional)',
                    hint: 'Building, flat or locality',
                    controller: _address2Controller,
                  ),
                  _buildInput(
                    label: 'Town / City',
                    hint: 'Enter town or city',
                    controller: _cityController,
                  ),
                  _buildInput(
                    label: 'State / County / Region',
                    hint: 'Enter state, county or region',
                    controller: _regionController,
                  ),
                  _buildInput(
                    label: 'Postcode / ZIP / PIN code',
                    hint: 'Enter postal code',
                    controller: _postalController,
                    keyboardType: TextInputType.text,
                  ),
                  _buildDropdown(
                    label: 'Address country',
                    hint: 'Select address country',
                    value: _addressCountry,
                    options: widget.countries,
                    onChanged: (selected) {
                      setState(() {
                        _addressCountry = selected;
                        _hasChanges = true;
                      });
                    },
                  ),
                  Text(
                    'Your address country can differ '
                    'from your country of work.',
                    style: TextStyle(
                      color: context.appColors.textSecondary,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================
  // STICKY SAVE BUTTON
  // ===========================================

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: BoxDecoration(
        color: context.appColors.background,
        border: Border(top: BorderSide(color: context.appColors.border)),
      ),
      child: SizedBox(
        height: 51,
        child: ElevatedButton(
          onPressed: _hasChanges ? _saveDetails : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: context.appColors.buttonPrimary,
            foregroundColor: context.appColors.buttonText,
            disabledBackgroundColor: context.appColors.disabledButton,
            disabledForegroundColor: context.appColors.disabledText,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: const Text(
            'Done',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
