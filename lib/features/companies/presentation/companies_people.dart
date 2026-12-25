import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/router/bottom_navigation.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'bloc/find_company_bloc.dart';
import 'bloc/sub_company_bloc.dart';
import 'bloc/sub_company_event.dart';
import 'bloc/sub_company_state.dart';
import 'package:flutter/material.dart';
import 'add_compnies.dart';
import '../domain/entities/sub_company_entity.dart';
import '../domain/entities/company_entity.dart';
import '../domain/entities/invite_people_entity.dart';
import 'invitation_details_page.dart';
import 'invite_company_admin.dart';

class CompaniesPeoplePage extends StatefulWidget {
  const CompaniesPeoplePage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectMobile = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'Apex Build',
    this.tradeName = '',
    this.createdById = '',
    this.createdByName = '',
    this.onInvitePeople,
    this.canAddCompany = true,
    this.canManageTeam = true,
  });

  final String projectId;
  final String companyId;
  final String projectMobile;
  final String projectName;
  final String companyName;
  final String tradeName;
  final String createdById;
  final String createdByName;
  final VoidCallback? onInvitePeople;
  final bool canAddCompany;
  final bool canManageTeam;

  @override
  State<CompaniesPeoplePage> createState() => _CompaniesPeoplePageState();
}

class _CompaniesPeoplePageState extends State<CompaniesPeoplePage> {
  Color get _background => context.appColors.background;
  Color get _surface => context.appColors.surface;
  Color get _field => context.appColors.inputBackground;
  Color get _border => context.appColors.border;
  Color get _muted => context.appColors.textSecondary;
  Color get _text => context.appColors.textPrimary;
  Color get _accent => context.appColors.primary;
  Color get _onAccent => WhiteAppTheme.isEnabled(context)
      ? Theme.of(context).colorScheme.onPrimary
      : AppColors.primaryText;

  bool _showCompanies = true;
  bool _searchOpen = false;
  String _query = '';
  String _peopleCompanyId = '';
  String? _peopleSubCompanyId;
  String _peopleContractorType = '';

  Iterable<SubCompanyEntity> _listedCompanies(FindCompanyState state) =>
      state.companies.where((company) => company.id.trim().isNotEmpty);

  CompanyEntity? _selectedCompany(FindCompanyState state) {
    for (final company in _listedCompanies(state)) {
      if (company.id == _peopleSubCompanyId) {
        return CompanyEntity(
          companyId: company.companyId,
          companyName: company.subCompanyName,
        );
      }
    }
    if (_peopleCompanyId.isNotEmpty && _peopleCompanyId == widget.companyId) {
      return CompanyEntity(
        companyId: widget.companyId,
        companyName: widget.companyName,
      );
    }
    return null;
  }

  final _searchController = TextEditingController();
  late final FindCompanyBloc _companiesBloc;
  late final SubCompanyBloc _invitesBloc;

  @override
  void initState() {
    super.initState();
    _companiesBloc = sl<FindCompanyBloc>();
    _invitesBloc = sl<SubCompanyBloc>();
    _loadCompanies();
  }

  void _loadCompanies() => _companiesBloc.add(
    SearchSubCompanies(
      projectId: widget.projectId,
      // companyId: widget.companyId,
    ),
  );

  @override
  void dispose() {
    _searchController.dispose();
    _companiesBloc.close();
    _invitesBloc.close();
    super.dispose();
  }

  Future<void> _addCompany() async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => AddCompaniesPage(
          projectId: widget.projectId,
          projectMobile: widget.projectMobile,
          companyId: widget.companyId,
          projectName: widget.projectName,
          companyName: widget.companyName,
        ),
      ),
    );
    if (mounted) _loadCompanies();
  }

  Future<void> _invitePeople() async {
    final selectedCompany = _selectedCompany(_companiesBloc.state);
    final matchingCompanies = _listedCompanies(
      _companiesBloc.state,
    ).where((company) => company.companyId == _peopleCompanyId).toList();
    final contractorType = _peopleContractorType.isNotEmpty
        ? _peopleContractorType
        : matchingCompanies.length == 1
        ? matchingCompanies.single.contractorType
        : '';
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InviteCompanyAdminPage(
          title: 'Invite people',
          requireSubCompany: false,
          companyId:
              selectedCompany?.companyId ??
              (_peopleCompanyId.isNotEmpty
                  ? _peopleCompanyId
                  : widget.companyId),
          projectId: widget.projectId,
          subCompanyId: _peopleSubCompanyId ?? '',
          contractorType: contractorType,
          companyName: selectedCompany?.companyName ?? widget.companyName,
          projectName: widget.projectName,
        ),
      ),
    );
    if (mounted) _loadInvitations();
  }

Future<void> _loadInvitations() async {
  // Use selected dropdown company ID.
  final companyId = _peopleSubCompanyId ?? _peopleCompanyId;

  try {
    final userId =
        (await sl<SecureStorage>().getUserId()).trim();

    final currentCompanyId =
        _peopleSubCompanyId ?? _peopleCompanyId;

    if (mounted &&
        userId.isNotEmpty &&
        currentCompanyId == companyId) {

      debugPrint('========== GET INVITE PEOPLE ==========');
      debugPrint('Login User ID: $userId');
      debugPrint('Project ID: ${widget.projectId}');
      debugPrint('Selected Company ID: $companyId');
      debugPrint('Parent Company ID: $_peopleCompanyId');
      debugPrint('Sub Company ID: $_peopleSubCompanyId');
      debugPrint('=======================================');

      _invitesBloc.add(
        GetInvitePeopleEvent(
          loginUserId: userId,
          companyId: companyId,
          projectId: widget.projectId,
          type: "project_wise",
        ),
      );
    }
  } catch (e) {
    debugPrint('Get Invite People Error: $e');

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not refresh invitations.'),
        ),
      );
    }
  }
}

  void _closeSearch() {
    _searchOpen = false;
    _searchController.clear();
    _query = '';
  }

  void _showPeople([SubCompanyEntity? company]) {
    setState(() {
      _peopleCompanyId = company?.companyId ?? '';
      _peopleSubCompanyId = company?.id;
      _peopleContractorType = company?.contractorType ?? '';
      _closeSearch();
      _showCompanies = false;
    });
    _loadInvitations();
  }

  void _inviteAdmin(SubCompanyEntity company) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InviteCompanyAdminPage(
          contractorType: company.contractorType,
          companyId: company.companyId,
          projectId: widget.projectId,
          subCompanyId: company.id,
          companyName: company.subCompanyName,
          projectName: widget.projectName,
        ),
      ),
    );
  }

  void _viewInvite(
    InvitePeopleEntity person,
    SubCompanyDetailEntity? detail,
    CompanyEntity? company,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InvitationDetailsPage(
          companyName: company?.companyName ?? detail?.subCompanyName ?? '',
          person: person,
          detail: detail,
        ),
      ),
    );
  }

  Text _label(
    String value, {
    double size = 11,
    Color? color,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    value,
    style: TextStyle(fontSize: size, color: color ?? _text, fontWeight: weight),
  );

  Widget _tabs() => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: _field,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        for (final companies in [true, false])
          Expanded(
            child: Semantics(
              selected: _showCompanies == companies,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: _showCompanies == companies
                      ? _surface
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                onPressed: () {
                  if (companies) {
                    setState(() => _showCompanies = true);
                  } else {
                    _showPeople();
                  }
                },
                child: _label(
                  companies ? 'Companies' : 'People',
                  color: _showCompanies == companies ? _accent : _muted,
                  weight: _showCompanies == companies
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _companyCard({
    required String name,
    bool isMainCompany = false,
    String mainLabel = 'Main company',
    String? description,
    String? details,
    String id = '',
    VoidCallback? onInviteAdmin,
    VoidCallback? onPeople,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.fromLTRB(10, 11, 10, 12),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: isMainCompany ? _accent : _border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 32,
              decoration: BoxDecoration(
                color: _field,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                mainLabel == 'Project owner'
                    ? Icons.person_outline_rounded
                    : Icons.business_rounded,
                size: 19,
                color: isMainCompany ? _accent : _muted,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(name, size: 13, weight: FontWeight.w600),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isMainCompany
                              ? _accent.withValues(alpha: 0.15)
                              : _field,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: _label(
                          isMainCompany ? mainLabel : 'Sub-company',
                          size: 9,
                          color: isMainCompany ? _accent : _muted,
                          weight: FontWeight.w600,
                        ),
                      ),
                      if (id.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            id,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9, color: _muted),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: 8),
          _label(description, size: 10, color: _muted),
        ],
        if (details != null && details.isNotEmpty) ...[
          const SizedBox(height: 4),
          _label(details, size: 10, color: _muted),
        ],
        if (onPeople != null) ...[
          const SizedBox(height: 7),
          Divider(height: 1, color: _border),
          const SizedBox(height: 3),
          Row(
            children: [
              if (onInviteAdmin != null)
                _cardAction('Invite admin', onInviteAdmin),
              _cardAction('People', onPeople),
            ],
          ),
        ],
      ],
    ),
  );

  Widget _cardAction(String label, VoidCallback onPressed) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: onPressed,
    child: _label(label, size: 10, color: _accent),
  );

  static final _missingRecords = RegExp(
    r'\brecords?\s+not\s+found\b',
    caseSensitive: false,
  );

  Widget _companyList(FindCompanyState state) {
    bool matches(String value) => value.toLowerCase().contains(_query);
    final error = state.error != null && _missingRecords.hasMatch(state.error!)
        ? null
        : state.error;
    final loading = state.loading;
    final companies = _listedCompanies(state)
        .where(
          (company) =>
              matches(company.subCompanyName) || matches(company.subCompanyNo),
        )
        .toList();
    final mainCompanyName = widget.companyName.trim().isNotEmpty
        ? widget.companyName.trim()
        : state.projectMainCompanyName.trim();
    final mainTradeName = widget.tradeName.trim().isNotEmpty
        ? widget.tradeName.trim()
        : state.projectTradeName.trim();
    final showMainCompany =
        mainCompanyName.isNotEmpty && matches(mainCompanyName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null || (companies.isEmpty && !showMainCompany))
          SizedBox(
            height: 220,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error ??
                        (_query.isEmpty
                            ? 'No project companies found'
                            : 'No matching companies'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 16),
                  ),
                  if (error != null || _query.isEmpty)
                    TextButton(
                      onPressed: _loadCompanies,
                      child: const Text(
                        'Retry',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                ],
              ),
            ),
          )
        else ...[
          if (showMainCompany)
            _companyCard(
              name: mainCompanyName,
              isMainCompany: true,
              details: mainTradeName.isEmpty ? null : 'Trade: $mainTradeName',
            ),
          for (final company in companies)
            _companyCard(
              name: company.subCompanyName,
              id: company.subCompanyNo,
              description: [
                if (company.contractorType.trim().isNotEmpty)
                  company.contractorType,
                if (company.companyName.trim().isNotEmpty)
                  'Company: ${company.companyName}',
              ].join(' · '),
              details: [
                if (company.tradeName.trim().isNotEmpty)
                  'Trade: ${company.tradeName}',
                if (company.projectName.trim().isNotEmpty)
                  'Project: ${company.projectName}',
                if (company.projectType.trim().isNotEmpty) company.projectType,
              ].join(' · '),
              onInviteAdmin: widget.canManageTeam
                  ? () => _inviteAdmin(company)
                  : null,
              onPeople: () => _showPeople(company),
            ),
        ],
      ],
    );
  }

  Widget _peopleList(FindCompanyState state, OutlineInputBorder border) {
    final companies = <String, SubCompanyEntity>{
      for (final company in _listedCompanies(state)) company.id: company,
    };
    final company = _selectedCompany(state);
    final error = state.error;
    final hasMainCompany =
        widget.companyId.trim().isNotEmpty &&
        widget.companyName.trim().isNotEmpty;
    final selectedKey =
        _peopleSubCompanyId ??
        (hasMainCompany && _peopleCompanyId == widget.companyId
            ? '__main__'
            : '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.createdByName.trim().isNotEmpty ||
            widget.createdById.trim().isNotEmpty)
          _companyCard(
            name: widget.createdByName.trim().isNotEmpty
                ? widget.createdByName.trim()
                : 'Project owner',
            isMainCompany: true,
            mainLabel: 'Project owner',
          ),
        _label('Company', weight: FontWeight.w600),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey(selectedKey),
          initialValue:
              companies.containsKey(selectedKey) || selectedKey == '__main__'
              ? selectedKey
              : '',
          hint: Text(
            state.loading ? 'Loading companies...' : 'Select company',
            style: TextStyle(fontSize: 13, color: _muted),
          ),
          isExpanded: true,
          dropdownColor: _surface,
          style: TextStyle(fontSize: 13, color: _text),
          items: [
            const DropdownMenuItem(value: '', child: Text('All companies')),
            if (hasMainCompany)
              DropdownMenuItem(
                value: '__main__',
                child: Text(widget.companyName),
              ),
            for (final entry in companies.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  entry.value.subCompanyName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        onChanged: state.loading ||
        (companies.isEmpty && !hasMainCompany)
    ? null
    : (id) {
        setState(() {
          final selected = companies[id];

          _peopleCompanyId = id == '__main__'
              ? widget.companyId
              : selected?.companyId ?? '';

          _peopleSubCompanyId = selected?.id;

          _peopleContractorType =
              selected?.contractorType ?? '';

          debugPrint('========== COMPANY SELECTED ==========');
          debugPrint('Dropdown ID: $id');
          debugPrint('Company Name: ${selected?.subCompanyName}');
          debugPrint('Parent Company ID: $_peopleCompanyId');
          debugPrint('Selected Sub Company ID: $_peopleSubCompanyId');
          debugPrint('API Company ID: '
              '${_peopleSubCompanyId ?? _peopleCompanyId}');
          debugPrint('======================================');
        });

        _loadInvitations();
      },
          decoration: InputDecoration(
            filled: true,
            fillColor: _surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            border: border,
            enabledBorder: border,
          ),
        ),
        if ((error != null && !_missingRecords.hasMatch(error)) ||
            (!state.loading &&
                error == null &&
                companies.isEmpty &&
                !hasMainCompany))
          SizedBox(
            height: 220,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error ??
                        (companies.isEmpty
                            ? 'No companies found'
                            : 'No people found'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 16),
                  ),
                  TextButton(
                    onPressed: _loadCompanies,
                    child: const Text('Retry', style: TextStyle(fontSize: 15)),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 15),
        ...[
          Row(
            children: [
              Expanded(
                child: _label(
                  company == null
                      ? 'All invitations'
                      : '${company.companyName} team',
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        BlocBuilder<SubCompanyBloc, SubCompanyState>(
          bloc: _invitesBloc,
          builder: (context, inviteState) {
            if (inviteState is SubCompanyLoading ||
                inviteState is SubCompanyInitial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (inviteState is SubCompanyError) {
              if (_missingRecords.hasMatch(inviteState.message)) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  Text(inviteState.message, style: TextStyle(color: _muted)),
                  TextButton(
                    onPressed: _loadInvitations,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            if (inviteState is! GetInvitePeopleSuccess)
              return const SizedBox.shrink();
            final members = <(InvitePeopleEntity, SubCompanyDetailEntity?)>[];
            for (final person in inviteState.response.result) {
              if (person.subCompanyDetails.isEmpty) {
                members.add((person, null));
              }
              for (final detail in person.subCompanyDetails) {
                members.add((person, detail));
              }
            }
            if (members.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No invitations found',
                    style: TextStyle(color: _muted),
                  ),
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final member in members)
                  _personCard(member.$1, member.$2, company),
                Padding(
                  padding: const EdgeInsets.fromLTRB(5, 12, 5, 0),
                  child: _label(
                    'Access starts after the invitation is accepted.',
                    size: 10,
                    color: _muted,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _personCard(
    InvitePeopleEntity person,
    SubCompanyDetailEntity? detail,
    CompanyEntity? company,
  ) {
    final initials = person.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();

    final roleName = detail == null || detail.roleName.trim().isEmpty
        ? 'Team member'
        : detail.roleName.trim();

    final subCompanyName =
        detail == null || detail.subCompanyName.trim().isEmpty
        ? 'Not available'
        : detail.subCompanyName.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: context.selectedColor(AppColors.inputBackground),
            child: _label(initials, size: 9, color: _accent),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Person name and role on the same line.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${person.name}',

                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(width: 6),

                    Flexible(
                      child: Text(
                        roleName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: _muted),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 3),

                // Label followed by the sub-company name.
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Sub company: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _muted,
                        ),
                      ),
                      TextSpan(
                        text: subCompanyName,
                        style: TextStyle(color: _muted),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 5,
                    color: context.mutedColor(AppColors.primary),
                  ),
                  const SizedBox(width: 4),
                  _label('Invited', size: 9, color: _muted),
                ],
              ),

              _cardAction(
                'View invite',
                () => _viewInvite(person, detail, company),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: _border),
    );

    return WorkspaceDirectExit(
      child: Scaffold(
        backgroundColor: _background,
        appBar: CustomAppBar(
          title: _showCompanies ? 'Companies' : 'People',
          subtitle: widget.projectName,
          actions: [
            if (_showCompanies)
              IconButton(
                tooltip: _searchOpen ? 'Close search' : 'Search companies',
                icon: Icon(_searchOpen ? Icons.close : Icons.search),
                onPressed: () => setState(() {
                  if (_searchOpen) {
                    _closeSearch();
                  } else {
                    _searchOpen = true;
                  }
                }),
              ),
          ],
        ),
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(15, 0, 15, 10),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  _tabs(),
                  const SizedBox(height: 15),
                  if (_showCompanies && _searchOpen) ...[
                    TextField(
                      controller: _searchController,
                      autofocus: true,
                      cursorColor: _accent,
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                      style: TextStyle(fontSize: 13, color: _text),
                      decoration: InputDecoration(
                        hintText: 'Company name or Dropline ID',
                        hintStyle: TextStyle(fontSize: 13, color: _muted),
                        isDense: true,
                        filled: true,
                        fillColor: _field,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: searchBorder,
                        enabledBorder: searchBorder,
                        focusedBorder: searchBorder.copyWith(
                          borderSide: BorderSide(color: _accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                  ],
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        if (_showCompanies) ...[
                          BlocBuilder<FindCompanyBloc, FindCompanyState>(
                            bloc: _companiesBloc,
                            builder: (_, state) => _companyList(state),
                          ),
                        ] else
                          BlocBuilder<FindCompanyBloc, FindCompanyState>(
                            bloc: _companiesBloc,
                            builder: (_, state) =>
                                _peopleList(state, searchBorder),
                          ),
                      ],
                    ),
                  ),
                  if (_showCompanies
                      ? widget.canAddCompany
                      : widget.canManageTeam) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: _onAccent,
                          minimumSize: const Size(0, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _showCompanies
                            ? _addCompany
                            : _peopleCompanyId.trim().isNotEmpty
                            ? _invitePeople
                            : null,
                        child: Text(
                          _showCompanies ? 'Add company' : 'Invite person',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
