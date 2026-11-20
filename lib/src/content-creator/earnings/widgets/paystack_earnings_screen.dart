import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smacredit/src/content-creator/earnings/models/creator_bank_detail_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/payout_balance_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/payout_request_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/paystack_earnings_dashboard_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/paystack_transaction_model.dart';
import 'package:smacredit/src/content-creator/earnings/repository/earnings_repository.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/theme/app_theme.dart';

/// Strima-only creator earnings screen — "Overview" (totals + monthly growth chart) and
/// "Transactions" (flat sale history), backed by the two paystack-earnings endpoints. Mirrors
/// PaymentsScreen's tabbed-pill layout (lib/src/payments/widgets/payments_widget.dart) since it
/// lives in the same drawer slot for Tese's Payment Links, but this is Strima's equivalent.
class PaystackEarningsScreen extends StatefulWidget {
  final VoidCallback onPop;
  const PaystackEarningsScreen({super.key, required this.onPop});

  @override
  State<PaystackEarningsScreen> createState() => _PaystackEarningsScreenState();
}

class _PaystackEarningsScreenState extends State<PaystackEarningsScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(isDark),
            const SizedBox(height: 15),
            _buildTabSelector(isDark),
            const SizedBox(height: 10),
            Expanded(
              child: switch (_tabIndex) {
                0 => _EarningsOverviewTab(isDark: isDark),
                1 => _EarningsTransactionsTab(isDark: isDark),
                _ => _PayoutsTab(isDark: isDark),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: widget.onPop,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                ),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ),
          Text(
            'Earnings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 38),
        ],
      ),
    );
  }

  Widget _buildTabSelector(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          _tab('Overview', 0, isDark),
          _tab('Transactions', 1, isDark),
          _tab('Payouts', 2, isDark),
        ],
      ),
    );
  }

  Widget _tab(String title, int index, bool isDark) {
    final isSelected = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? Colors.white : brandGreen)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? Colors.white38 : Colors.grey.shade600),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Overview tab ────────────────────────────────────────────────────────────

class _EarningsOverviewTab extends StatefulWidget {
  final bool isDark;
  const _EarningsOverviewTab({required this.isDark});

  @override
  State<_EarningsOverviewTab> createState() => _EarningsOverviewTabState();
}

class _EarningsOverviewTabState extends State<_EarningsOverviewTab> {
  bool _loading = true;
  PaystackEarningsDashboard? _dashboard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await get_paystack_earnings_dashboard();
    if (!mounted) return;
    setState(() {
      _dashboard = result;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final subTextColor = widget.isDark ? Colors.white60 : Colors.black54;
    final textColor = widget.isDark ? Colors.white : Colors.black;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_dashboard == null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  'Could not load earnings. Pull to retry.',
                  style: TextStyle(color: subTextColor),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final d = _dashboard!;
    final currencyFormat = NumberFormat.currency(symbol: '${d.currency} ', decimalDigits: 2);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Total Earnings',
                  value: currencyFormat.format(d.totalEarnings),
                  isDark: widget.isDark,
                  highlight: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'This Month',
                  value: currencyFormat.format(d.currentMonthEarnings),
                  isDark: widget.isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Growth',
                  value:
                      '${d.earningsGrowthPercent >= 0 ? '+' : ''}${d.earningsGrowthPercent.toStringAsFixed(1)}%',
                  isDark: widget.isDark,
                  valueColor: d.earningsGrowthPercent >= 0 ? brandGreen : Colors.redAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Last 12 Months',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: _MonthlyEarningsChart(
              data: d.monthlyEarnings,
              isDark: widget.isDark,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  final bool highlight;
  final Color? valueColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.isDark,
    this.highlight = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight
            ? brandGreen
            : (isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade100),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlight
                  ? Colors.white70
                  : (isDark ? Colors.white60 : Colors.black54),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: highlight
                  ? Colors.white
                  : (valueColor ?? (isDark ? Colors.white : Colors.black)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyEarningsChart extends StatelessWidget {
  final List<MonthlyEarning> data;
  final bool isDark;

  const _MonthlyEarningsChart({required this.data, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final maxY = data.map((e) => e.total).fold<double>(0, (a, b) => a > b ? a : b);
    final safeMaxY = maxY <= 0 ? 1.0 : maxY * 1.2;

    return BarChart(
      BarChartData(
        maxY: safeMaxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final entry = data[group.x.toInt()];
              return BarTooltipItem(
                '${entry.label}\n${entry.total.toStringAsFixed(2)}',
                TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= data.length) return const SizedBox.shrink();
                // Only label every other month so labels don't overlap on 12 bars.
                if (index % 2 != 0) return const SizedBox.shrink();
                final shortLabel = data[index].label.split(' ').first;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    shortLabel,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (int i = 0; i < data.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data[i].total,
                  color: brandGreen,
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── Transactions tab ─────────────────────────────────────────────────────────

class _EarningsTransactionsTab extends StatefulWidget {
  final bool isDark;
  const _EarningsTransactionsTab({required this.isDark});

  @override
  State<_EarningsTransactionsTab> createState() => _EarningsTransactionsTabState();
}

class _EarningsTransactionsTabState extends State<_EarningsTransactionsTab> {
  bool _loading = true;
  List<PaystackTransaction>? _transactions;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await get_paystack_transactions();
    if (!mounted) return;
    setState(() {
      _transactions = result;
      _loading = false;
    });
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'video':
        return Icons.play_circle_outline;
      case 'channel':
        return Icons.storefront_outlined;
      case 'playlist':
        return Icons.queue_music_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : Colors.black;
    final subTextColor = widget.isDark ? Colors.white60 : Colors.black54;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final transactions = _transactions;
    if (transactions == null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  'Could not load transactions. Pull to retry.',
                  style: TextStyle(color: subTextColor),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  'No transactions yet.',
                  style: TextStyle(color: subTextColor),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: transactions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final tx = transactions[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: brandGreen.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_iconForType(tx.type), color: brandGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title ?? tx.type,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (tx.buyer != null && tx.buyer!.isNotEmpty) tx.buyer,
                          if (tx.date != null) dateFormat.format(tx.date!),
                        ].join(' · '),
                        style: TextStyle(color: subTextColor, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  '+${tx.currency} ${tx.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Payouts tab ───────────────────────────────────────────────────────────────

class _PayoutsTab extends StatefulWidget {
  final bool isDark;
  const _PayoutsTab({required this.isDark});

  @override
  State<_PayoutsTab> createState() => _PayoutsTabState();
}

class _PayoutsTabState extends State<_PayoutsTab> {
  bool _loading = true;
  PayoutBalance? _balance;
  List<PayoutRequest>? _requests;
  CreatorBankDetail? _bankDetail;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      get_payout_balance(),
      get_my_payout_requests(),
      get_bank_details(),
    ]);
    if (!mounted) return;
    setState(() {
      _balance = results[0] as PayoutBalance?;
      _requests = results[1] as List<PayoutRequest>?;
      _bankDetail = results[2] as CreatorBankDetail?;
      _loading = false;
    });
  }

  Future<void> _openRequestSheet() async {
    final balance = _balance;
    if (balance == null) return;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RequestPayoutSheet(balance: balance),
    );
    if (submitted == true) _load();
  }

  Future<void> _openBankDetailsSheet() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BankDetailsSheet(existing: _bankDetail),
    );
    if (saved == true) _load();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'paid':
        return brandGreen;
      case 'rejected':
        return Colors.redAccent;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : Colors.black;
    final subTextColor = widget.isDark ? Colors.white60 : Colors.black54;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final balance = _balance;
    final currencyFormat = balance != null
        ? NumberFormat.currency(symbol: '${balance.currency} ', decimalDigits: 2)
        : null;
    final hasBankDetails = _bankDetail != null;
    final hasEnoughBalance = balance != null && balance.availableBalance >= balance.minPayoutAmount;
    final canRequest = hasBankDetails && hasEnoughBalance;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (balance == null)
            SizedBox(
              height: 200,
              child: Center(
                child: Text('Could not load balance. Pull to retry.',
                    style: TextStyle(color: subTextColor)),
              ),
            )
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: brandGreen,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Available for Payout',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currencyFormat!.format(balance.availableBalance),
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Minimum payout: ${currencyFormat.format(balance.minPayoutAmount)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!hasBankDetails) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(widget.isDark ? 0.1 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Add your bank details before requesting a payout.',
                        style: TextStyle(color: textColor, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _openBankDetailsSheet,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brandGreen,
                    side: BorderSide(color: brandGreen),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Set Up Banking Details',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_bankDetail!.bankName} · ${_bankDetail!.accountNumber}',
                      style: TextStyle(color: subTextColor, fontSize: 12.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openBankDetailsSheet,
                    child: Text('Edit',
                        style: TextStyle(color: brandGreen, fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: canRequest ? _openRequestSheet : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: brandGreen.withOpacity(0.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: Text(
                    hasEnoughBalance ? 'Request Payout' : 'Balance below minimum payout',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
          Text(
            'Payout History',
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 14),
          if (_requests == null)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Center(
                child: Text('Could not load payout history.', style: TextStyle(color: subTextColor)),
              ),
            )
          else if (_requests!.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Center(
                child: Text('No payout requests yet.', style: TextStyle(color: subTextColor)),
              ),
            )
          else
            ..._requests!.map((r) {
              final fmt = NumberFormat.currency(symbol: '${r.currency} ', decimalDigits: 2);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: widget.isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          fmt.format(r.amount),
                          style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor(r.status).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            r.status.toUpperCase(),
                            style: TextStyle(
                              color: _statusColor(r.status),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${r.bankName} · ${r.bankAccountNumber}',
                      style: TextStyle(color: subTextColor, fontSize: 12),
                    ),
                    if (r.createdAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm').format(r.createdAt!),
                        style: TextStyle(color: subTextColor, fontSize: 12),
                      ),
                    ],
                    if (r.status == 'rejected' && r.adminNote != null && r.adminNote!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Note: ${r.adminNote}',
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RequestPayoutSheet extends StatefulWidget {
  final PayoutBalance balance;
  const _RequestPayoutSheet({required this.balance});

  @override
  State<_RequestPayoutSheet> createState() => _RequestPayoutSheetState();
}

class _RequestPayoutSheetState extends State<_RequestPayoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final res = await request_payout({
      'amount': double.tryParse(_amountController.text) ?? 0,
    });

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res.data != null) {
      Navigator.pop(context, true);
    } else {
      CustomMessageHandler().showErrorSnakeBar(
        context,
        res.errorMessage ?? 'Something went wrong. Try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormat =
        NumberFormat.currency(symbol: '${widget.balance.currency} ', decimalDigits: 2);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121212) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Request Payout',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Available balance: ${currencyFormat.format(widget.balance.availableBalance)}',
              style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Paid to your saved bank account.',
              style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount <= 0) return 'Enter a valid amount';
                if (amount > widget.balance.availableBalance) return 'Exceeds available balance';
                if (amount < widget.balance.minPayoutAmount) {
                  return 'Minimum payout is ${currencyFormat.format(widget.balance.minPayoutAmount)}';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('SUBMIT REQUEST', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BankDetailsSheet extends StatefulWidget {
  final CreatorBankDetail? existing;
  const _BankDetailsSheet({this.existing});

  @override
  State<_BankDetailsSheet> createState() => _BankDetailsSheetState();
}

class _BankDetailsSheetState extends State<_BankDetailsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _accountHolderNameController =
      TextEditingController(text: widget.existing?.accountHolderName);
  late final _accountNumberController =
      TextEditingController(text: widget.existing?.accountNumber);
  late final _bankNameController = TextEditingController(text: widget.existing?.bankName);
  late final _bankCodeController = TextEditingController(text: widget.existing?.bankCode);
  bool _submitting = false;

  @override
  void dispose() {
    _accountHolderNameController.dispose();
    _accountNumberController.dispose();
    _bankNameController.dispose();
    _bankCodeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final res = await save_bank_details({
      'account_holder_name': _accountHolderNameController.text.trim(),
      'account_number': _accountNumberController.text.trim(),
      'bank_name': _bankNameController.text.trim(),
      'bank_code': _bankCodeController.text.trim(),
    });

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res.data != null) {
      Navigator.pop(context, true);
    } else {
      CustomMessageHandler().showErrorSnakeBar(
        context,
        res.errorMessage ?? 'Something went wrong. Try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121212) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Banking Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Used for payouts of your Strima earnings.',
              style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _accountHolderNameController,
              decoration: const InputDecoration(
                labelText: 'Account Holder Name',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accountNumberController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Account Number',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bankNameController,
              decoration: const InputDecoration(
                labelText: 'Bank Name',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bankCodeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Branch Code (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
