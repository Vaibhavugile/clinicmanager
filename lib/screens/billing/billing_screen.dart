
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/models/invoice_model.dart';
import '../../providers/billing_provider.dart';
import '../../providers/clinic_provider.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  InvoiceType? _selectedType;
  InvoiceStatus? _selectedStatus;

  // Invoice date filter: defaults to today's invoices.
  String _datePreset = 'today';
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  bool _initialized = false;

  final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeBilling();
    });
  }

  Future<void> _initializeBilling() async {
    final clinic = context.read<ClinicProvider>();
    final clinicId = clinic.clinicId;

    if (clinicId == null || clinicId.isEmpty) return;

    await context.read<BillingProvider>().initialize(
          clinicId: clinicId,
          branchId: clinic.branchId,
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  Future<void> _createInvoice({
    InvoiceType type = InvoiceType.individual,
  }) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.createInvoice,
      arguments: type,
    );

    if (!mounted) return;

    if (result == true) {
      await context.read<BillingProvider>().refresh();
    }
  }

  Future<void> _openInvoice(InvoiceModel invoice) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.invoices,
      arguments: invoice.id,
    );

    if (!mounted) return;

    if (result == true) {
      await context.read<BillingProvider>().refresh();
    }
  }

  // ============================================================
  // FILTERS
  // ============================================================

  void _setTypeFilter(InvoiceType? type) {
    setState(() {
      _selectedType = type;
    });

    context.read<BillingProvider>().setTypeFilter(type);
  }

  void _setStatusFilter(InvoiceStatus? status) {
    setState(() {
      _selectedStatus = status;
    });

    context.read<BillingProvider>().setStatusFilter(status);
  }

  void _search(String value) {
    context.read<BillingProvider>().search(value);
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _selectedType = null;
      _selectedStatus = null;
      _datePreset = 'today';
      _customStartDate = null;
      _customEndDate = null;
    });

    context.read<BillingProvider>().clearFilters();
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  DateTime _oneMonthAgo(DateTime value) {
    final targetMonth = value.month == 1 ? 12 : value.month - 1;
    final targetYear = value.month == 1 ? value.year - 1 : value.year;
    final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
    return DateTime(
      targetYear,
      targetMonth,
      value.day > lastDay ? lastDay : value.day,
    );
  }

  bool _matchesDateFilter(InvoiceModel invoice) {
    final invoiceDay = _dateOnly(invoice.invoiceDate);
    final today = _dateOnly(DateTime.now());

    switch (_datePreset) {
      case 'today':
        return invoiceDay == today;
      case 'month':
        final start = _dateOnly(_oneMonthAgo(DateTime.now()));
        return !invoiceDay.isBefore(start) && !invoiceDay.isAfter(today);
      case 'custom':
        if (_customStartDate == null || _customEndDate == null) {
          return true;
        }
        final start = _dateOnly(_customStartDate!);
        final end = _dateOnly(_customEndDate!);
        return !invoiceDay.isBefore(start) && !invoiceDay.isAfter(end);
      case 'all':
      default:
        return true;
    }
  }

  Future<void> _chooseCustomDateRange() async {
    final now = DateTime.now();
    final initialStart = _customStartDate ?? _dateOnly(now);
    final initialEnd = _customEndDate ?? _dateOnly(now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(now) ? _dateOnly(now) : initialStart,
        end: initialEnd.isAfter(now) ? _dateOnly(now) : initialEnd,
      ),
      helpText: 'Select invoice date range',
      saveText: 'Apply',
    );

    if (!mounted || picked == null) return;

    setState(() {
      _datePreset = 'custom';
      _customStartDate = _dateOnly(picked.start);
      _customEndDate = _dateOnly(picked.end);
    });
  }

  Widget _dateFilterChip(String value, String label) {
    final selected = _datePreset == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _datePreset = value),
        selectedColor: const Color(0xFFEAF1FF),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected
              ? const Color(0xFF3867D6)
              : const Color(0xFFE9EDF3),
        ),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected
              ? const Color(0xFF3867D6)
              : const Color(0xFF788397),
        ),
      ),
    );
  }

  String get _dateFilterLabel {
    if (_datePreset == 'custom' &&
        _customStartDate != null && _customEndDate != null) {
      return '${DateFormat('dd MMM yyyy').format(_customStartDate!)} - '
          '${DateFormat('dd MMM yyyy').format(_customEndDate!)}';
    }
    switch (_datePreset) {
      case 'month': return 'Last 1 month';
      case 'all': return 'All time';
      case 'custom': return 'Custom dates';
      default: return 'Today';
    }
  }


  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Consumer<BillingProvider>(
          builder: (context, billing, _) {
            return RefreshIndicator(
              onRefresh: billing.refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildHero(billing),
                  ),
                  SliverToBoxAdapter(
                    child: _buildStats(billing),
                  ),
                  SliverToBoxAdapter(
                    child: _buildQuickActions(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildCollectionOverview(billing),
                  ),
                  SliverToBoxAdapter(
                    child: _buildInvoiceHeader(billing),
                  ),
                  SliverToBoxAdapter(
                    child: _buildFilters(billing),
                  ),
                  _buildInvoiceList(billing),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 30),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xFF3867D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Billing & Finance',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF202B3C),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Invoices, payments and collections',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8490A3),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh billing',
            onPressed: () {
              context.read<BillingProvider>().refresh();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HERO
  // ============================================================

  Widget _buildHero(BillingProvider billing) {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF244C9A),
            Color(0xFF3978D8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3867D6).withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total collected',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'All invoices',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            _currency.format(billing.totalCollected),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.20),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _heroMetric(
                  'Total billed',
                  _currency.format(billing.totalBilled),
                ),
              ),
              Container(
                width: 1,
                height: 35,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _heroMetric(
                  'Outstanding',
                  _currency.format(billing.totalOutstanding),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ============================================================
  // STATS
  // ============================================================

  Widget _buildStats(BillingProvider billing) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.75,
        children: [
          _statCard(
            title: 'Total invoices',
            value: '${billing.totalInvoices}',
            icon: Icons.receipt_long_outlined,
            color: const Color(0xFF3867D6),
            background: const Color(0xFFEAF1FF),
          ),
          _statCard(
            title: 'Paid',
            value: '${billing.paidInvoices}',
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF16845B),
            background: const Color(0xFFE8F7F0),
          ),
          _statCard(
            title: 'Partially paid',
            value: '${billing.partiallyPaidInvoices}',
            icon: Icons.timelapse_rounded,
            color: const Color(0xFFB7791F),
            background: const Color(0xFFFFF5E8),
          ),
          _statCard(
            title: 'Unpaid',
            value: '${billing.unpaidInvoices}',
            icon: Icons.pending_actions_rounded,
            color: const Color(0xFFD9534F),
            background: const Color(0xFFFFEEEE),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE9EDF3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF202B3C),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8490A3),
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF202B3C),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _actionCard(
                  title: 'Create invoice',
                  subtitle: 'New patient bill',
                  icon: Icons.add_circle_outline_rounded,
                  color: const Color(0xFF3867D6),
                  onTap: () => _createInvoice(),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _actionCard(
                  title: 'Appointment bill',
                  subtitle: 'Completed visit',
                  icon: Icons.calendar_month_outlined,
                  color: const Color(0xFF16845B),
                  onTap: () => _createInvoice(
                    type: InvoiceType.appointment,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _actionCard(
                  title: 'Individual bill',
                  subtitle: 'Patient charges',
                  icon: Icons.person_outline_rounded,
                  color: const Color(0xFF8A54C7),
                  onTap: () => _createInvoice(
                    type: InvoiceType.individual,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _actionCard(
                  title: 'Sales invoice',
                  subtitle: 'Products and sales',
                  icon: Icons.shopping_bag_outlined,
                  color: const Color(0xFFB7791F),
                  onTap: () => _createInvoice(
                    type: InvoiceType.sales,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE9EDF3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF202B3C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xFF8490A3),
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

  // ============================================================
  // COLLECTION OVERVIEW
  // ============================================================

  Widget _buildCollectionOverview(BillingProvider billing) {
    final billed = billing.totalBilled;
    final collected = billing.totalCollected;

    final progress = billed <= 0
        ? 0.0
        : (collected / billed).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 23, 18, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Collection overview',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFF202B3C),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Payments received against generated invoices',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF8490A3),
            ),
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: _collectionMetric(
                  'Collected',
                  _currency.format(collected),
                  const Color(0xFF16845B),
                ),
              ),
              Expanded(
                child: _collectionMetric(
                  'Remaining',
                  _currency.format(billing.totalOutstanding),
                  const Color(0xFFB7791F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFE9EDF3),
              valueColor: const AlwaysStoppedAnimation(
                Color(0xFF16845B),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${(progress * 100).toStringAsFixed(1)}% collected',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF16845B),
                ),
              ),
              const Spacer(),
              Text(
                'Today: ${_currency.format(billing.todayCollection)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8490A3),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _collectionMetric(
    String title,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF8490A3),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: color,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ============================================================
  // INVOICE HEADER
  // ============================================================

  Widget _buildInvoiceHeader(BillingProvider billing) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoices',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF202B3C),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Manage your clinic invoices',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF8490A3),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${billing.filteredInvoices.where(_matchesDateFilter).length} records',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8490A3),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // FILTERS
  // ============================================================

  Widget _buildFilters(BillingProvider billing) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Invoice date',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF526078),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _dateFilterChip('today', 'Today'),
                _dateFilterChip('month', 'Last 1 month'),
                _dateFilterChip('all', 'All time'),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      _datePreset == 'custom' ? _dateFilterLabel : 'Custom',
                    ),
                    onPressed: _chooseCustomDateRange,
                    backgroundColor: _datePreset == 'custom'
                        ? const Color(0xFFEAF1FF)
                        : Colors.white,
                    side: BorderSide(
                      color: _datePreset == 'custom'
                          ? const Color(0xFF3867D6)
                          : const Color(0xFFE9EDF3),
                    ),
                    labelStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search invoice, patient or phone...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: Color(0xFFE9EDF3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: Color(0xFFE9EDF3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(
                  label: 'All',
                  selected: _selectedType == null,
                  onTap: () => _setTypeFilter(null),
                ),
                _filterChip(
                  label: 'Appointments',
                  selected:
                      _selectedType == InvoiceType.appointment,
                  onTap: () => _setTypeFilter(
                    InvoiceType.appointment,
                  ),
                ),
                _filterChip(
                  label: 'Individual',
                  selected:
                      _selectedType == InvoiceType.individual,
                  onTap: () => _setTypeFilter(
                    InvoiceType.individual,
                  ),
                ),
                _filterChip(
                  label: 'Sales',
                  selected: _selectedType == InvoiceType.sales,
                  onTap: () => _setTypeFilter(
                    InvoiceType.sales,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _statusFilterChip('All statuses', null),
                _statusFilterChip('Paid', InvoiceStatus.paid),
                _statusFilterChip(
                  'Partial',
                  InvoiceStatus.partiallyPaid,
                ),
                _statusFilterChip(
                  'Unpaid',
                  InvoiceStatus.unpaid,
                ),
                _statusFilterChip(
                  'Cancelled',
                  InvoiceStatus.cancelled,
                ),
                if (_selectedType != null ||
                    _selectedStatus != null ||
                    _searchController.text.isNotEmpty ||
                    _datePreset != 'today')
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: const Color(0xFFEAF1FF),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected
              ? const Color(0xFF3867D6)
              : const Color(0xFFE9EDF3),
        ),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected
              ? const Color(0xFF3867D6)
              : const Color(0xFF788397),
        ),
      ),
    );
  }

  Widget _statusFilterChip(
    String label,
    InvoiceStatus? status,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: _selectedStatus == status,
        onSelected: (_) => _setStatusFilter(status),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFEAF1FF),
        side: BorderSide(
          color: _selectedStatus == status
              ? const Color(0xFF3867D6)
              : const Color(0xFFE9EDF3),
        ),
        labelStyle: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _selectedStatus == status
              ? const Color(0xFF3867D6)
              : const Color(0xFF788397),
        ),
      ),
    );
  }

  // ============================================================
  // INVOICE LIST
  // ============================================================

  Widget _buildInvoiceList(BillingProvider billing) {
    if (billing.isLoading && !billing.isInitialized) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (billing.errorMessage != null &&
        billing.invoices.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildErrorState(billing),
      );
    }

    final invoices = billing.filteredInvoices
        .where(_matchesDateFilter)
        .toList();

    if (invoices.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildEmptyState(),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return _buildInvoiceCard(invoices[index]);
          },
          childCount: invoices.length,
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceModel invoice) {
    final status = invoice.calculatedStatus;
    final statusColor = _statusColor(status);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openInvoice(invoice),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 11),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE9EDF3),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: Color(0xFF3867D6),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.invoiceNumber,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF202B3C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          invoice.patientName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF788397),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _statusBadge(status, statusColor),
                ],
              ),
              const SizedBox(height: 15),
              const Divider(
                height: 1,
                color: Color(0xFFEDF0F5),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: _invoiceInfo(
                      'Invoice date',
                      DateFormat('dd MMM yyyy')
                          .format(invoice.invoiceDate),
                    ),
                  ),
                  Expanded(
                    child: _invoiceInfo(
                      'Invoice type',
                      _typeLabel(invoice.type),
                    ),
                  ),
                  Expanded(
                    child: _invoiceInfo(
                      'Total amount',
                      _currency.format(invoice.grossTotal),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FB),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _smallAmount(
                        'Paid',
                        invoice.totalPaid,
                        const Color(0xFF16845B),
                      ),
                    ),
                    Expanded(
                      child: _smallAmount(
                        'Balance',
                        invoice.balanceDue,
                        invoice.balanceDue > 0
                            ? const Color(0xFFB7791F)
                            : const Color(0xFF16845B),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF8490A3),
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

  Widget _invoiceInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Color(0xFF8490A3),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Color(0xFF39465A),
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _smallAmount(
    String label,
    double amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Color(0xFF8490A3),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _currency.format(amount),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(
    InvoiceStatus status,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  // ============================================================
  // LABELS
  // ============================================================

  String _typeLabel(InvoiceType type) {
    switch (type) {
      case InvoiceType.appointment:
        return 'Appointment';
      case InvoiceType.individual:
        return 'Individual';
      case InvoiceType.sales:
        return 'Sales';
    }
  }

  String _statusLabel(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.draft:
        return 'Draft';
      case InvoiceStatus.unpaid:
        return 'Unpaid';
      case InvoiceStatus.partiallyPaid:
        return 'Partial';
      case InvoiceStatus.paid:
        return 'Paid';
      case InvoiceStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _statusColor(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.draft:
        return const Color(0xFF788397);
      case InvoiceStatus.unpaid:
        return const Color(0xFFD9534F);
      case InvoiceStatus.partiallyPaid:
        return const Color(0xFFB7791F);
      case InvoiceStatus.paid:
        return const Color(0xFF16845B);
      case InvoiceStatus.cancelled:
        return const Color(0xFF8490A3);
    }
  }

  // ============================================================
  // EMPTY / ERROR STATES
  // ============================================================

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF1FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: Color(0xFF3867D6),
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'No invoices found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Color(0xFF202B3C),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Your invoices will appear here after you create them.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF8490A3),
            ),
          ),
          const SizedBox(height: 19),
          FilledButton.icon(
            onPressed: () => _createInvoice(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create invoice'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BillingProvider billing) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: Color(0xFFD9534F),
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to load invoices',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              billing.errorMessage ?? 'Please try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF8490A3),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: billing.refresh,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
