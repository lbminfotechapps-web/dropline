import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/features/companies/domain/entities/invite_people_entity.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_bloc.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_event.dart';
import 'package:dropline/features/companies/presentation/bloc/sub_company_state.dart';

import '../services/certificate_documents.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/api_constant/dio_client.dart';
import 'package:dropline/features/certificate/data/certificat_datasource.dart';
import 'package:dropline/features/certificate/data/repositories.dart';
import 'package:dropline/features/certificate/domain/usecases/certificate_usecase.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_bloc.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_event.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

enum CertificateFilter { All, Expired, Expiring }

class CertificatesPage extends StatelessWidget {
  const CertificatesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider<Areabloc>(
    create: (_) => Areabloc(
      areausecase: CertificateUsecase(
        certificateRepository: CertificateRepositoryImp(
          Certificatedatasource(sl<DioClient>()),
        ),
      ),
    ),
    child: const CertificatesScreen(),
  );
}

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key, this.onAddCertificate});

  final VoidCallback? onAddCertificate;

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isShareRequest = false;
  CertificateFilter _selectedFilter = CertificateFilter.All;
  bool _selectionMode = false;
  bool _showSearch = false;
  String _searchText = '';

  bool _loading = true;
  List<CertificateEntity> _certificates = [];
  String? _loadError;
  int _loadSequence = 0;
  bool _sharing = false;

  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadCertificates();

    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _loadCertificates() async {
    final sequence = ++_loadSequence;
    final filter = _selectedFilter;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted || sequence != _loadSequence) return;
      context.read<Areabloc>().add(
        GetCertificateEvent(userId: userId, type: filter.name),
      );
    } catch (_) {
      if (!mounted || sequence != _loadSequence) return;
      setState(() {
        _loading = false;
        _loadError = 'Unable to load certificates.';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CertificateEntity> get _filteredCertificates {
    return _certificates.where((certificate) {
      final matchesSearch =
          certificate.certificateName.toLowerCase().contains(_searchText) ||
          certificate.certificateId.toLowerCase().contains(_searchText);

      return matchesSearch;
    }).toList();
  }

  void _toggleSelectionMode() {
    if (_sharing || _loading) return;
    setState(() {
      _selectionMode = !_selectionMode;

      if (!_selectionMode) {
        _selectedIds.clear();
      }
    });
  }

  Future<void> _shareCertificatesToPerson({
    required InvitePeopleEntity person,
    required List<CertificateEntity> certificates,
    required String userId,
  }) async {
    if (!mounted || certificates.isEmpty) return;

    final certificateIds = certificates
        .map((item) => item.certificateId)
        .join(',');
    if (certificates.any(_isCertificateExpired)) {
      throw Exception('Expired certificates cannot be shared.');
    }
    final Map<String, dynamic> jsonData = {
      'login_user_id': userId,
      'certifictae_id': certificateIds,
      'invite_to_id': person.userId,
      'admin_owner_name': person.name,
      'mobile_no': person.mobileNo,
    };

    setState(() {
      _isShareRequest = true;
      _sharing = true;
    });

    // Call Certificate Share Event
    context.read<Areabloc>().add(ShareCertificateInvite(jsonData: jsonData));
  }

  Future<void> _shareSelected() async {
    if (_sharing || _loading) {
      return;
    }

    final selected = _certificates
        .where(
          (item) =>
              _selectedIds.contains(item.certificateId) &&
              !_isCertificateExpired(item),
        )
        .toList();

    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a valid certificate to share.'),
        ),
      );

      return;
    }

    setState(() {
      _sharing = true;
    });

    try {
      final userId = await sl<SecureStorage>().getUserId();

      if (!mounted) return;

      if (userId.trim().isEmpty) {
        throw Exception('Login user not available');
      }

      final person = await _showInvitePeopleBottomSheet(
        userId: userId,
        certificateCount: selected.length,
      );

      if (!mounted || person == null) return;

      await _shareCertificatesToPerson(
        person: person,
        certificates: selected,
        userId: userId,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isShareRequest = false;
        _sharing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to share certificates: $e')),
      );
    } finally {
      if (mounted && !_isShareRequest) {
        setState(() {
          _sharing = false;
        });
      }
    }
  }

  Future<InvitePeopleEntity?> _showInvitePeopleBottomSheet({
    required String userId,
    required int certificateCount,
  }) async {
    final bloc = context.read<SubCompanyBloc>();

    bloc.add(GetInvitePeopleEvent(loginUserId: userId, type: 'user-wise'));

    InvitePeopleEntity? selectedPerson;
    String searchText = '';

    return showModalBottomSheet<InvitePeopleEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, update) {
            final colors = context.appColors;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.70,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Bottom sheet handle
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: colors.border,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Header
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Share Certificates',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                color: colors.iconColor,
                              ),
                            ),
                          ],
                        ),

                        Text(
                          'Share $certificateCount selected '
                          'certificates with a person.',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Search people
                        TextField(
                          onChanged: (value) {
                            update(() {
                              searchText = value.trim().toLowerCase();
                            });
                          },
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search people',
                            hintStyle: TextStyle(color: colors.textSecondary),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: colors.iconColor,
                            ),
                            filled: true,
                            fillColor: colors.cardBackground,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: colors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: colors.primary),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Invite people list
                        Expanded(
                          child: BlocBuilder<SubCompanyBloc, SubCompanyState>(
                            bloc: bloc,
                            builder: (context, state) {
                              if (state is SubCompanyLoading ||
                                  state is SubCompanyInitial) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }

                              if (state is SubCompanyError) {
                                return Center(
                                  child: TextButton(
                                    onPressed: () {
                                      bloc.add(
                                        GetInvitePeopleEvent(
                                          loginUserId: userId,
                                          type: 'user-wise',
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Unable to load people. '
                                      'Tap to retry.',
                                    ),
                                  ),
                                );
                              }

                              final allPeople = _getInvitePeople(state);

                              final people = allPeople.where((person) {
                                return person.name.toLowerCase().contains(
                                      searchText,
                                    ) ||
                                    person.mobileNo.toLowerCase().contains(
                                      searchText,
                                    );
                              }).toList();

                              if (people.isEmpty) {
                                return Center(
                                  child: Text(
                                    'No matching people',
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                );
                              }

                              return ListView.separated(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: people.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final person = people[index];

                                  return _buildInvitePersonTile(
                                    person: person,
                                    selected:
                                        selectedPerson?.userId == person.userId,
                                    onTap: () {
                                      update(() {
                                        selectedPerson = person;
                                      });
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Share button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: selectedPerson == null
                                ? null
                                : () {
                                    Navigator.pop(sheetContext, selectedPerson);
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.buttonPrimary,
                              foregroundColor: colors.buttonText,
                              disabledBackgroundColor: colors.disabledButton,
                              disabledForegroundColor: colors.disabledText,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            icon: const Icon(Icons.send_rounded),
                            label: Text(
                              'Share Certificates ($certificateCount)',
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
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<Areabloc, Certificatestate>(
      listener: (context, state) {
        // ============================================
        // SHARE CERTIFICATE RESPONSE
        // ============================================

        if (_isShareRequest) {
          if (state.status == CertificateStatus.loading) {
            return;
          }

          if (state.status == CertificateStatus.success) {
            setState(() {
              _sharing = false;
              _isShareRequest = false;
              _selectionMode = false;
              _selectedIds.clear();
            });

            return;
          }

          if (state.status == CertificateStatus.failure) {
            setState(() {
              _sharing = false;
              _isShareRequest = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.errorMessage ?? 'Unable to share certificates.',
                ),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );

            return;
          }

          return;
        }

        // ============================================
        // GET CERTIFICATE LIST RESPONSE
        // ============================================

        if (state.status == CertificateStatus.success) {
          setState(() {
            _loading = false;
            _loadError = null;
            _certificates = List.of(state.certificates);
          });
        } else if (state.status == CertificateStatus.failure) {
          setState(() {
            _loading = false;
            _loadError = state.errorMessage ?? 'Unable to load certificates.';
          });
        }
      },
      child: WorkspaceDirectExit(
        child: Scaffold(
          backgroundColor: context.appColors.background,
        
          appBar: CustomAppBar(
            title: 'Certificates',
            // Use the CustomAppBar actions parameter.
            actions: [
              IconButton(
                tooltip: _showSearch ? 'Close search' : 'Search certificates',
                icon: Icon(
                  _showSearch ? Icons.close_rounded : Icons.search_rounded,
                  color: context.appColors.iconColor,
                ),
                onPressed: () {
                  if (_showSearch) {
                    _searchController.clear();
                    FocusScope.of(context).unfocus();
                  }
                  setState(() => _showSearch = !_showSearch);
                },
              ),
              TextButton(
                onPressed: _sharing || _loading ? null : _toggleSelectionMode,
                child: Text(
                  _selectionMode ? 'Cancel' : 'Select',
                  style: TextStyle(
                    color: context.appColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              PopupMenuButton<bool>(
                tooltip: 'Shared certificates',
                icon: Icon(Icons.more_horiz, color: context.appColors.iconColor),
                color: context.appColors.surface,
                onSelected: _showSharedPeople,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: false, child: Text('Sent')),
                  PopupMenuItem(value: true, child: Text('Received')),
                ],
              ),
            ],
          ),
        
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                children: [
                  if (_showSearch) ...[
                    _buildSearchField(),
                    const SizedBox(height: 16),
                  ],
        
                  _buildFilters(),
        
                  const SizedBox(height: 16),
        
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _loadError != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_loadError!),
                                TextButton(
                                  onPressed: _loadCertificates,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : _filteredCertificates.isEmpty
                        ? _buildEmptyState()
                        : _buildCertificateList(),
                  ),
        
                  const SizedBox(height: 12),
        
                  _buildBottomButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSharedPeople(bool received) async {
    String userId;
    try {
      userId = (await sl<SecureStorage>().getUserId()).trim();
    } catch (_) {
      userId = '';
    }
    if (!mounted) return;
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load people. Please sign in again.'),
        ),
      );
      return;
    }
    final peopleBloc = sl<SubCompanyBloc>();
    void loadPeople() => peopleBloc.add(
      GetInvitePeopleEvent(loginUserId: userId, type: 'user-wise'),
    );
    loadPeople();
    InvitePeopleEntity? person;
    try {
      var search = '';
      person = await showModalBottomSheet<InvitePeopleEntity>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.appColors.background,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, update) => SizedBox(
            height: MediaQuery.sizeOf(context).height * .7,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          received ? 'Shared by' : 'Shared with',
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search people',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        update(() => search = value.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: BlocBuilder<SubCompanyBloc, SubCompanyState>(
                      bloc: peopleBloc,
                      builder: (context, state) {
                        if (state is SubCompanyInitial ||
                            state is SubCompanyLoading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (state is SubCompanyError) {
                          return Center(
                            child: TextButton(
                              onPressed: loadPeople,
                              child: const Text(
                                'Unable to load people. Tap to retry.',
                              ),
                            ),
                          );
                        }
                        final people = _getInvitePeople(state)
                            .where(
                              (person) =>
                                  person.name.toLowerCase().contains(search) ||
                                  person.mobileNo.contains(search),
                            )
                            .toList();
                        if (people.isEmpty)
                          return Center(
                            child: Text(
                              'No matching people',
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                              ),
                            ),
                          );
                        return ListView.separated(
                          itemCount: people.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, index) => _buildInvitePersonTile(
                            person: people[index],
                            selected: false,
                            onTap: () =>
                                Navigator.pop(sheetContext, people[index]),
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
    } finally {
      await peopleBloc.close();
    }
    if (!mounted || person == null) return;
    await _openSharedCertificates(person, userId, received);
  }

  Future<void> _openSharedCertificates(
    InvitePeopleEntity person,
    String userId,
    bool received,
  ) async {
    final bloc = Areabloc(areausecase: context.read<Areabloc>().areausecase);
    void load() => bloc.add(
      GetSentReceivedCertificateEvent(
        userId: userId,
        sendTo: person.userId,
        type: received ? 'Received' : 'Send',
      ),
    );
    load();
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            backgroundColor: context.appColors.background,
            appBar: CustomAppBar(title: person.name),
            body: BlocBuilder<Areabloc, Certificatestate>(
              bloc: bloc,
              builder: (context, state) {
                if (state.status == CertificateStatus.initial ||
                    state.status == CertificateStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.status == CertificateStatus.failure) {
                  return Center(
                    child: TextButton(
                      onPressed: load,
                      child: Text(
                        state.errorMessage ??
                            'Unable to load certificates. Tap to retry.',
                      ),
                    ),
                  );
                }
                final certificates =
                    state.sharerceivedCertificates?.result ?? [];
                if (certificates.isEmpty)
                  return Center(
                    child: Text(
                      'No shared certificates',
                      style: TextStyle(color: context.appColors.textSecondary),
                    ),
                  );
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: certificates.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final certificate = certificates[index];

                    final documentUrl = certificateDocumentUrl(
                      certificate.certificateFile,
                    );
                    final path = (Uri.tryParse(documentUrl)?.path ?? '')
                        .toLowerCase();
                    final isImage = RegExp(
                      r'\.(jpg|jpeg|png|gif|webp)$',
                    ).hasMatch(path);
                    return Card(
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: isImage
                                ? Image.network(
                                    documentUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(
                                      Icons.broken_image_outlined,
                                      color: context.appColors.iconColor,
                                    ),
                                  )
                                : Icon(
                                    Icons.description_outlined,
                                    color: context.appColors.iconColor,
                                  ),
                          ),
                        ),
                        title: Text(
                          certificate.certificateName.isEmpty
                              ? 'Certificate'
                              : certificate.certificateName,
                        ),
                        subtitle: Text(
                          received
                              ? certificate.shareFromEmpName
                              : certificate.shareToEmpName,
                        ),
                        onTap: () {
                          if (documentUrl.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No document is available.'),
                              ),
                            );
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _CertificateDocumentPage(
                                title: certificate.certificateName,
                                url: documentUrl,
                                isImage: isImage,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      );
    } finally {
      await bloc.close();
    }
  }

  String _getPersonInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (name.trim().isEmpty) return '?';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<InvitePeopleEntity> _getInvitePeople(SubCompanyState state) {
    debugPrint('Invite People State: ${state.runtimeType}');

    if (state is GetInvitePeopleSuccess) {
      return state.response.result;
    }

    return [];
  }

  Widget _buildInvitePersonTile({
    required InvitePeopleEntity person,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = context.appColors;

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: colors.primary.withOpacity(0.15),
                child: Text(
                  _getPersonInitials(person.name),
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      person.mobileNo,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? colors.primary : colors.iconColor,
                size: 23,
              ),
            ],
          ),
        ),
      ),
    );
  }
  // ----------------------------------------------------
  // SEARCH FIELD
  // ----------------------------------------------------

  Widget _buildSearchField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: context.appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.border),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: TextStyle(fontSize: 14, color: context.appColors.textPrimary),
        cursorColor: context.appColors.primary,
        decoration: InputDecoration(
          hintText: 'Search certificates',
          hintStyle: TextStyle(
            color: context.appColors.textSecondary,
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 23,
            color: context.appColors.iconColor,
          ),
          suffixIcon: _searchText.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: context.appColors.iconColor,
                    size: 19,
                  ),
                  onPressed: _searchController.clear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // FILTER TABS
  // ----------------------------------------------------

  Widget _buildFilters() {
    return Row(
      children: [
        _filterButton(title: 'All', filter: CertificateFilter.All),

        const SizedBox(width: 8),

        _filterButton(title: 'Expiring', filter: CertificateFilter.Expiring),

        const SizedBox(width: 8),

        _filterButton(title: 'Expired', filter: CertificateFilter.Expired),
      ],
    );
  }

  Widget _filterButton({
    required String title,
    required CertificateFilter filter,
  }) {
    final selected = _selectedFilter == filter;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (_loading || _sharing || filter == _selectedFilter) {
            return;
          }

          setState(() {
            _selectedFilter = filter;

            // Clear previous selections
            _selectedIds.clear();
          });

          _loadCertificates();
        },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 37,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? context.appColors.primary
                : context.appColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? context.appColors.primary
                  : context.appColors.border,
            ),
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w500,
              color: selected
                  ? context.appColors.primaryText
                  : context.appColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // EMPTY STATE
  // ----------------------------------------------------

  Widget _buildEmptyState() {
    final hasSearch = _searchText.isNotEmpty;

    final isTrulyEmpty = _certificates.isEmpty;

    final title = isTrulyEmpty
        ? 'No certificates yet'
        : hasSearch
        ? 'No matching certificates'
        : 'No certificates in this category';

    final subtitle = isTrulyEmpty
        ? 'Add a PDF or photo to start.'
        : hasSearch
        ? 'Try searching with a different name.'
        : 'Try another filter to see your certificates.';

    return Center(
      child: Transform.translate(
        offset: const Offset(0, -26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              color: context.appColors.iconColor,
              size: 48,
            ),

            const SizedBox(height: 22),

            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.foregroundColor(
                  AppColors.certificateTextPrimary,
                ),
                fontSize: 19,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isCertificateExpired(CertificateEntity certificate) {
    return certificate.isExpired();
  }

  // ----------------------------------------------------
  // CERTIFICATE LIST
  // ----------------------------------------------------

  Widget _buildCertificateList() {
    final items = _filteredCertificates;

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = _selectedIds.contains(item.certificateId);
        final isExpired = _isCertificateExpired(item);
        final documentUrl = certificateDocumentUrl(item.certificateFile);
        final imagePath = (Uri.tryParse(documentUrl)?.path ?? '').toLowerCase();
        final isImage = RegExp(
          r'\.(jpg|jpeg|png|gif|webp)$',
        ).hasMatch(imagePath);

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (_sharing) return;

            if (_selectionMode) {
              // Prevent expired certificate selection
              if (isExpired) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Expired certificates cannot be shared.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                return;
              }

              setState(() {
                if (isSelected) {
                  _selectedIds.remove(item.certificateId);
                } else {
                  _selectedIds.add(item.certificateId);
                }
              });
            } else {
              if (documentUrl.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No document is available.')),
                );

                return;
              }

              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _CertificateDocumentPage(
                    title: item.certificateName,
                    url: documentUrl,
                    isImage: isImage,
                  ),
                ),
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appColors.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.appColors.border),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: isImage
                        ? Image.network(
                            documentUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.broken_image_outlined,
                              color: context.linkColor(
                                AppColors.certificateIcon,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.description_outlined,
                            size: 28,
                            color: context.appColors.iconColor,
                          ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.certificateName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.foregroundColor(
                            AppColors.certificateTextPrimary,
                          ),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.issuedBy.isEmpty
                            ? 'ID: ${item.certificateId}'
                            : 'Issued by: ${item.issuedBy}',
                        style: TextStyle(
                          color: context.mutedColor(
                            AppColors.certificateTextSecondary,
                          ),
                          fontSize: 11,
                        ),
                      ),
                      if (item.expiryDate.isNotEmpty) ...[
                        const SizedBox(height: 4),

                        Text(
                          isExpired
                              ? 'Expired: ${item.expiryDate}'
                              : 'Expiry: ${item.expiryDate}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isExpired
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isExpired
                                ? Colors.red
                                : context.appColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_selectionMode)
                  if (isExpired)
                    Tooltip(
                      message: 'Expired certificates cannot be shared',
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 22,
                        color: context.appColors.disabledText,
                      ),
                    )
                  else
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected
                          ? context.appColors.primary
                          : context.appColors.iconColor,
                    )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.appColors.iconColor,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ----------------------------------------------------
  // BOTTOM BUTTON
  // ----------------------------------------------------

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _sharing || _loading
            ? null
            : _selectionMode
            ? (_selectedIds.isEmpty ? null : _shareSelected)
            : () async {
                final result = await context.push('/addCertifiate');

                if (result != null && mounted) {
                  _loadCertificates();
                }
              },

        style: ElevatedButton.styleFrom(
          backgroundColor: context.appColors.buttonPrimary,
          foregroundColor: context.appColors.buttonText,
          disabledBackgroundColor: context.appColors.disabledButton,
          disabledForegroundColor: context.appColors.disabledText,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),

        icon: _sharing
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.appColors.disabledText,
                ),
              )
            : Icon(
                _selectionMode ? Icons.share_outlined : Icons.add_rounded,
                size: 22,
              ),

        label: Text(
          _sharing
              ? 'Sharing certificates...'
              : _selectionMode
              ? 'Share selected (${_selectedIds.length})'
              : 'Add Certificate',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _CertificateDocumentPage extends StatefulWidget {
  const _CertificateDocumentPage({
    required this.title,
    required this.url,
    required this.isImage,
  });

  final String title;
  final String url;
  final bool isImage;

  @override
  State<_CertificateDocumentPage> createState() =>
      _CertificateDocumentPageState();
}

class _CertificateDocumentPageState extends State<_CertificateDocumentPage> {
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final isPdf = (Uri.tryParse(widget.url)?.path ?? '').toLowerCase().endsWith(
      '.pdf',
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _failed || (!widget.isImage && !isPdf)
          ? const Center(child: Text('Unable to display this document.'))
          : widget.isImage
          ? Center(
              child: InteractiveViewer(
                child: Image.network(
                  widget.url,
                  errorBuilder: (_, __, ___) =>
                      const Text('Unable to load this document.'),
                ),
              ),
            )
          : SfPdfViewer.network(
              widget.url,
              onDocumentLoadFailed: (_) => setState(() => _failed = true),
            ),
    );
  }
}
