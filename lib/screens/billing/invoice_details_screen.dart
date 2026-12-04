
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/invoice_model.dart';
import '../../providers/billing_provider.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final String invoiceId;

  const InvoiceDetailsScreen({
    super.key,
    required this.invoiceId,
  });

  @override
  State<InvoiceDetailsScreen> createState() =>
      _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState
    extends State<InvoiceDetailsScreen> {
  final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  final _dateFormat = DateFormat('dd MMM yyyy');
  final _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');

  InvoiceModel? _invoice;
  bool _isLoading = true;
  bool _isSavingPayment = false;
  bool _isCancelling = false;
  bool _isSavingInvoice = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInvoice();
    });
  }

  Future<void> _loadInvoice() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final invoice = await context
          .read<BillingProvider>()
          .getInvoice(widget.invoiceId);

      if (!mounted) return;

      setState(() {
        _invoice = invoice;
        _isLoading = false;
        if (invoice == null) {
          _error = 'Invoice not found.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  // ============================================================
  // STATUS
  // ============================================================

  String _statusLabel(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.draft:
        return 'Draft';
      case InvoiceStatus.unpaid:
        return 'Unpaid';
      case InvoiceStatus.partiallyPaid:
        return 'Partially paid';
      case InvoiceStatus.paid:
        return 'Paid';
      case InvoiceStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _statusColor(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.draft:
        return const Color(0xFF64748B);
      case InvoiceStatus.unpaid:
        return const Color(0xFFD97706);
      case InvoiceStatus.partiallyPaid:
        return const Color(0xFF3867D6);
      case InvoiceStatus.paid:
        return const Color(0xFF16845B);
      case InvoiceStatus.cancelled:
        return const Color(0xFFDC4C4C);
    }
  }

  String _typeLabel(InvoiceType type) {
    switch (type) {
      case InvoiceType.appointment:
        return 'Appointment invoice';
      case InvoiceType.individual:
        return 'Individual invoice';
      case InvoiceType.sales:
        return 'Sales invoice';
    }
  }

  String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.bankTransfer:
        return 'Bank transfer';
      case PaymentMethod.cheque:
        return 'Cheque';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  IconData _paymentMethodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return Icons.payments_outlined;
      case PaymentMethod.upi:
        return Icons.qr_code_2_rounded;
      case PaymentMethod.card:
        return Icons.credit_card_rounded;
      case PaymentMethod.bankTransfer:
        return Icons.account_balance_outlined;
      case PaymentMethod.cheque:
        return Icons.receipt_long_outlined;
      case PaymentMethod.other:
        return Icons.more_horiz_rounded;
    }
  }

  // ============================================================
  // COLLECT PAYMENT
  // ============================================================

  Future<void> _showCollectPaymentDialog() async {
    final invoice = _invoice;

    if (invoice == null ||
        invoice.status == InvoiceStatus.cancelled ||
        invoice.status == InvoiceStatus.draft ||
        invoice.balanceDue <= 0) {
      return;
    }

    final amountController = TextEditingController(
      text: invoice.balanceDue.toStringAsFixed(2),
    );

    final referenceController = TextEditingController();
    final notesController = TextEditingController();

    PaymentMethod selectedMethod = PaymentMethod.cash;
    String? validationError;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !_isSavingPayment,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final amount =
                double.tryParse(amountController.text) ?? 0;

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Collect payment',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FC),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Column(
                          children: [
                            _dialogAmountRow(
                              'Invoice total',
                              invoice.grossTotal,
                            ),
                            const SizedBox(height: 9),
                            _dialogAmountRow(
                              'Already received',
                              invoice.totalPaid,
                            ),
                            const Divider(height: 20),
                            _dialogAmountRow(
                              'Balance due',
                              invoice.balanceDue,
                              strong: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 19),
                      const Text(
                        'Amount received (₹)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        controller: amountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) {
                          setDialogState(() {
                            validationError = null;
                          });
                        },
                        decoration: _dialogInputDecoration(
                          hint: 'Enter amount',
                          icon: Icons.currency_rupee_rounded,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('Full balance'),
                            onPressed: () {
                              amountController.text =
                                  invoice.balanceDue.toStringAsFixed(2);
                              setDialogState(() {});
                            },
                          ),
                          ActionChip(
                            label: const Text('Half balance'),
                            onPressed: () {
                              amountController.text =
                                  (invoice.balanceDue / 2)
                                      .toStringAsFixed(2);
                              setDialogState(() {});
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 17),
                      const Text(
                        'Payment method',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      DropdownButtonFormField<PaymentMethod>(
                        value: selectedMethod,
                        isExpanded: true,
                        decoration: _dialogInputDecoration(
                          hint: 'Select payment method',
                          icon: Icons.payments_outlined,
                        ),
                        items: PaymentMethod.values.map((method) {
                          return DropdownMenuItem<PaymentMethod>(
                            value: method,
                            child: Text(
                              _paymentMethodLabel(method),
                            ),
                          );
                        }).toList(),
                        onChanged: (method) {
                          if (method == null) return;
                          setDialogState(() {
                            selectedMethod = method;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Transaction reference (optional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        controller: referenceController,
                        decoration: _dialogInputDecoration(
                          hint: 'UPI ID / cheque number',
                          icon: Icons.tag_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Notes (optional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: _dialogInputDecoration(
                          hint: 'Add payment notes',
                        ),
                      ),
                      if (validationError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          validationError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDC4C4C),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      if (amount > 0 &&
                          amount <= invoice.balanceDue) ...[
                        const SizedBox(height: 13),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF7F0),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                color: Color(0xFF16845B),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Remaining after payment: '
                                  '${_currency.format(invoice.balanceDue - amount)}',
                                  style: const TextStyle(
                                    color: Color(0xFF16845B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSavingPayment
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: _isSavingPayment
                      ? null
                      : () async {
                          if (amount <= 0) {
                            setDialogState(() {
                              validationError =
                                  'Enter an amount greater than zero.';
                            });
                            return;
                          }

                          if (amount > invoice.balanceDue) {
                            setDialogState(() {
                              validationError =
                                  'Amount cannot exceed balance due.';
                            });
                            return;
                          }

                          setState(() {
                            _isSavingPayment = true;
                          });

                          final success = await context
                              .read<BillingProvider>()
                              .recordPayment(
                                invoiceId: invoice.id,
                                amount: amount,
                                method: selectedMethod,
                                transactionReference:
                                    referenceController.text
                                            .trim()
                                            .isEmpty
                                        ? null
                                        : referenceController.text.trim(),
                                notes: notesController.text
                                        .trim()
                                        .isEmpty
                                    ? null
                                    : notesController.text.trim(),
                                paymentDate: DateTime.now(),
                              );

                          if (!mounted) return;

                          setState(() {
                            _isSavingPayment = false;
                          });

                          if (!success) {
                            setDialogState(() {
                              validationError =
                                  context.read<BillingProvider>()
                                          .errorMessage ??
                                      'Unable to record payment.';
                            });
                            return;
                          }

                          Navigator.pop(dialogContext, true);
                        },
                  icon: _isSavingPayment
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isSavingPayment ? 'Saving...' : 'Record payment',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF3867D6),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
    referenceController.dispose();
    notesController.dispose();

    if (result == true && mounted) {
      await _loadInvoice();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment recorded successfully.'),
          backgroundColor: Color(0xFF16845B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ============================================================
  // EDIT APPOINTMENT INVOICE ITEMS
  // ============================================================

  Future<void> _showEditInvoiceDialog() async {
    final invoice = _invoice;
    if (invoice == null ||
        invoice.type != InvoiceType.appointment ||
        invoice.appointmentId == null ||
        invoice.status == InvoiceStatus.cancelled ||
        invoice.status == InvoiceStatus.draft) {
      return;
    }

    final drafts = invoice.items
        .map((item) => _InvoiceItemDraft.fromItem(item))
        .toList();
    if (drafts.isEmpty) {
      drafts.add(_InvoiceItemDraft.newTreatment());
    }

    String? validationError;

    final editedItems = await showDialog<List<InvoiceItem>>(
      context: context,
      barrierDismissible: !_isSavingInvoice,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double estimateTotal() {
              return drafts.fold<double>(0, (sum, draft) {
                final qty = double.tryParse(draft.quantity.text) ?? 0;
                final price = double.tryParse(draft.unitPrice.text) ?? 0;
                final discount = double.tryParse(draft.discount.text) ?? 0;
                final tax = double.tryParse(draft.tax.text) ?? 0;
                final taxable = (qty * price - discount).clamp(0, double.infinity).toDouble();
                return sum + taxable + taxable * tax / 100;
              });
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Edit appointment invoice',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              content: SizedBox(
                width: 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add, edit or remove billed treatments and charges. The linked appointment total will update after saving.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF788397)),
                      ),
                      const SizedBox(height: 14),
                      ...List.generate(drafts.length, (index) {
                        final draft = drafts[index];
                        return Container(
                          key: ValueKey(draft),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F8FA),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFE5E9F0)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Item ${index + 1}',
                                      style: const TextStyle(fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove item',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: drafts.length == 1
                                        ? null
                                        : () {
                                            setDialogState(() {
                                              drafts.removeAt(index).dispose();
                                              validationError = null;
                                            });
                                          },
                                    icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC4C4C)),
                                  ),
                                ],
                              ),
                              TextField(
                                controller: draft.description,
                                decoration: _dialogInputDecoration(hint: 'Treatment / item name'),
                                onChanged: (_) => setDialogState(() {}),
                              ),
                              const SizedBox(height: 9),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: draft.quantity,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _dialogInputDecoration(hint: 'Quantity'),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: draft.unitPrice,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _dialogInputDecoration(hint: 'Unit price ₹'),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: draft.discount,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _dialogInputDecoration(hint: 'Discount ₹'),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: draft.tax,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _dialogInputDecoration(hint: 'Tax %'),
                                      onChanged: (_) => setDialogState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      OutlinedButton.icon(
                        onPressed: () {
                          setDialogState(() {
                            drafts.add(_InvoiceItemDraft.newTreatment());
                          });
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add treatment / charge'),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF1FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text('Revised invoice total', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            Text(
                              _currency.format((estimateTotal() - invoice.discountAmount + invoice.taxAmount + invoice.roundOff).clamp(0, double.infinity)),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF2858B8)),
                            ),
                          ],
                        ),
                      ),
                      if (validationError != null) ...[
                        const SizedBox(height: 10),
                        Text(validationError!, style: const TextStyle(color: Color(0xFFDC4C4C), fontSize: 12)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    final items = <InvoiceItem>[];
                    for (final draft in drafts) {
                      final description = draft.description.text.trim();
                      final quantity = double.tryParse(draft.quantity.text);
                      final unitPrice = double.tryParse(draft.unitPrice.text);
                      final discount = double.tryParse(draft.discount.text) ?? 0;
                      final tax = double.tryParse(draft.tax.text) ?? 0;
                      if (description.isEmpty || quantity == null || quantity <= 0 ||
                          unitPrice == null || unitPrice < 0 || discount < 0 || tax < 0) {
                        setDialogState(() {
                          validationError = 'Enter a name, positive quantity and valid amount for every item.';
                        });
                        return;
                      }
                      items.add(InvoiceItem(
                        id: draft.id,
                        description: description,
                        referenceId: draft.referenceId,
                        itemType: draft.itemType,
                        quantity: quantity,
                        unitPrice: unitPrice,
                        discount: discount,
                        taxPercentage: tax,
                      ));
                    }
                    final revised = invoice.copyWith(items: items);
                    if (revised.grossTotal + 0.001 < invoice.totalPaid) {
                      setDialogState(() {
                        validationError = 'The revised total cannot be less than the amount already collected (${_currency.format(invoice.totalPaid)}).';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, items);
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save changes'),
                ),
              ],
            );
          },
        );
      },
    );

    for (final draft in drafts) {
      draft.dispose();
    }

    if (editedItems == null || !mounted) return;

    setState(() => _isSavingInvoice = true);
    final success = await context.read<BillingProvider>().updateAppointmentInvoice(
      invoiceId: invoice.id,
      updatedInvoice: invoice.copyWith(items: editedItems),
    );
    if (!mounted) return;
    setState(() => _isSavingInvoice = false);

    if (!success) {
      _showMessage(
        context.read<BillingProvider>().errorMessage ??
            'Unable to update invoice.',
      );
      return;
    }

    await _loadInvoice();
    if (!mounted) return;
    _showMessage('Invoice and linked appointment updated successfully.');
  }

  // ============================================================
  // CANCEL INVOICE
  // ============================================================

  Future<void> _cancelInvoice() async {
    final invoice = _invoice;

    if (invoice == null) return;

    if (invoice.totalPaid > 0) {
      _showMessage(
        'This invoice has payments. Resolve or refund payments before cancellation.',
      );
      return;
    }

    if (invoice.status == InvoiceStatus.cancelled) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Cancel invoice?',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This invoice will be marked as cancelled. '
                'This action cannot be undone from this screen.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Keep invoice'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC4C4C),
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Cancel invoice'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isCancelling = true;
    });

    final success = await context
        .read<BillingProvider>()
        .cancelInvoice(invoiceId: invoice.id);

    if (!mounted) return;

    setState(() {
      _isCancelling = false;
    });

    if (!success) {
      _showMessage(
        context.read<BillingProvider>().errorMessage ??
            'Unable to cancel invoice.',
      );
      return;
    }

    await _loadInvoice();

    if (!mounted) return;

    _showMessage('Invoice cancelled.');
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Invoice details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadInvoice,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF3867D6),
        ),
      );
    }

    if (_invoice == null) {
      return _buildErrorState(
        _error ?? 'Unable to load invoice.',
      );
    }

    final invoice = _invoice!;

    return RefreshIndicator(
      onRefresh: _loadInvoice,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInvoiceHeader(invoice),
                  const SizedBox(height: 17),
                  _buildOverviewStats(invoice),
                  const SizedBox(height: 17),
                  _buildPatientCard(invoice),
                  if (invoice.doctorName != null &&
                      invoice.doctorName!.isNotEmpty) ...[
                    const SizedBox(height: 17),
                    _buildDoctorCard(invoice),
                  ],
                  const SizedBox(height: 17),
                  _buildItemsCard(invoice),
                  const SizedBox(height: 17),
                  _buildTotalsCard(invoice),
                  const SizedBox(height: 17),
                  _buildPaymentSummary(invoice),
                  const SizedBox(height: 17),
                  _buildPaymentHistory(invoice),
                  if (invoice.notes?.isNotEmpty == true) ...[
                    const SizedBox(height: 17),
                    _buildTextCard(
                      'Internal notes',
                      invoice.notes ?? '',
                      Icons.notes_rounded,
                    ),
                  ],
                  if (invoice.terms?.isNotEmpty == true) ...[
                    const SizedBox(height: 17),
                    _buildTextCard(
                      'Terms & conditions',
                      invoice.terms ?? '',
                      Icons.description_outlined,
                    ),
                  ],
                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
          _buildBottomActions(invoice),
        ],
      ),
    );
  }

  // ============================================================
  // INVOICE HEADER
  // ============================================================

  Widget _buildInvoiceHeader(InvoiceModel invoice) {
    final statusColor = _statusColor(invoice.calculatedStatus);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFF3867D6),
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.invoiceNumber.isEmpty
                          ? 'Invoice'
                          : invoice.invoiceNumber,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _typeLabel(invoice.type),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8490A3),
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge(
                _statusLabel(invoice.calculatedStatus),
                statusColor,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0xFFE9EDF3)),
          const SizedBox(height: 12),
          _infoRow(
            'Invoice date',
            _dateFormat.format(invoice.invoiceDate),
          ),
          if (invoice.dueDate != null) ...[
            const SizedBox(height: 10),
            _infoRow(
              'Due date',
              _dateFormat.format(invoice.dueDate!),
            ),
          ],
          const SizedBox(height: 10),
          _infoRow(
            'Invoice ID',
            invoice.id,
            small: true,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // OVERVIEW STATS
  // ============================================================

  Widget _buildOverviewStats(InvoiceModel invoice) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Invoice total',
            _currency.format(invoice.grossTotal),
            const Color(0xFF3867D6),
            Icons.receipt_long_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Received',
            _currency.format(invoice.totalPaid),
            const Color(0xFF16845B),
            Icons.check_circle_outline_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Balance',
            _currency.format(invoice.balanceDue),
            const Color(0xFFD97706),
            Icons.account_balance_wallet_outlined,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PATIENT
  // ============================================================

  Widget _buildPatientCard(InvoiceModel invoice) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Patient information',
            Icons.person_outline_rounded,
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: const Color(0xFFEAF1FF),
                child: Text(
                  invoice.patientName.isEmpty
                      ? 'P'
                      : invoice.patientName[0].toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF3867D6),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.patientName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      invoice.patientPhone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8490A3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DOCTOR
  // ============================================================

  Widget _buildDoctorCard(InvoiceModel invoice) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Consulting doctor',
            Icons.medical_services_outlined,
          ),
          const SizedBox(height: 13),
          Text(
            invoice.doctorName!,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ITEMS
  // ============================================================

  Widget _buildItemsCard(InvoiceModel invoice) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Invoice items',
            Icons.list_alt_rounded,
          ),
          const SizedBox(height: 15),
          Row(
            children: const [
              Expanded(
                flex: 5,
                child: Text(
                  'DESCRIPTION',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8490A3),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'QTY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8490A3),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'TOTAL',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8490A3),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const Divider(color: Color(0xFFE9EDF3)),
          ...invoice.items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.description,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _currency.format(item.unitPrice),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF8490A3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${item.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _currency.format(item.total),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ============================================================
  // TOTALS
  // ============================================================

  Widget _buildTotalsCard(InvoiceModel invoice) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Payment breakdown',
            Icons.calculate_outlined,
          ),
          const SizedBox(height: 15),
          _moneyRow('Subtotal', invoice.subtotal),
          const SizedBox(height: 9),
          _moneyRow('Item discount', -invoice.itemDiscount),
          const SizedBox(height: 9),
          _moneyRow('Invoice discount', -invoice.discountAmount),
          const SizedBox(height: 9),
          _moneyRow('Tax', invoice.totalTax),
          const SizedBox(height: 9),
          _moneyRow('Round off', invoice.roundOff),
          const Divider(height: 25),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grand total',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                _currency.format(invoice.grossTotal),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF3867D6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PAYMENT SUMMARY
  // ============================================================

  Widget _buildPaymentSummary(InvoiceModel invoice) {
    final total = invoice.grossTotal;
    final paid = invoice.totalPaid;

    final progress = total <= 0
        ? 0.0
        : (paid / total).clamp(0.0, 1.0);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Payment status',
            Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: 17),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Collection progress',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF788397),
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFE9EDF3),
              color: const Color(0xFF16845B),
            ),
          ),
          const SizedBox(height: 18),
          _moneyRow('Total amount', total),
          const SizedBox(height: 10),
          _moneyRow('Total received', paid),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Outstanding balance',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                _currency.format(invoice.balanceDue),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: invoice.balanceDue <= 0
                      ? const Color(0xFF16845B)
                      : const Color(0xFFD97706),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PAYMENT HISTORY
  // ============================================================

  Widget _buildPaymentHistory(InvoiceModel invoice) {
    final payments = [...invoice.payments];

    payments.sort((a, b) {
      return b.paymentDate.compareTo(a.paymentDate);
    });

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle(
                  'Payment history',
                  Icons.history_rounded,
                ),
              ),
              Text(
                '${payments.length} payment${payments.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8490A3),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (payments.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 25),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 32,
                    color: Color(0xFFB8C0CC),
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No payments received yet',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8490A3),
                    ),
                  ),
                ],
              ),
            )
          else
            ...payments.map(_buildPaymentRow),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(InvoicePayment payment) {
    final completed = payment.status == PaymentStatus.completed;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 39,
            width: 39,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              _paymentMethodIcon(payment.method),
              size: 19,
              color: const Color(0xFF3867D6),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _paymentMethodLabel(payment.method),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _dateTimeFormat.format(payment.paymentDate),
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8490A3),
                  ),
                ),
                if (payment.transactionReference != null &&
                    payment.transactionReference!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Ref: ${payment.transactionReference}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF788397),
                    ),
                  ),
                ],
                if (payment.notes != null &&
                    payment.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    payment.notes!,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF788397),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                _statusBadge(
                  completed ? 'Completed' : payment.status.name,
                  completed
                      ? const Color(0xFF16845B)
                      : const Color(0xFF8490A3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _currency.format(payment.amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: completed
                  ? const Color(0xFF16845B)
                  : const Color(0xFF596579),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NOTES
  // ============================================================

  Widget _buildTextCard(
    String title,
    String text,
    IconData icon,
  ) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(title, icon),
          const SizedBox(height: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: Color(0xFF596579),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Widget _buildBottomActions(InvoiceModel invoice) {
    final canCollect = invoice.calculatedStatus !=
            InvoiceStatus.cancelled &&
        invoice.calculatedStatus != InvoiceStatus.draft &&
        invoice.balanceDue > 0;

    final canCancel = invoice.calculatedStatus !=
            InvoiceStatus.cancelled &&
        invoice.totalPaid <= 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE9EDF3)),
        ),
      ),
      child: Row(
        children: [
          if (invoice.type == InvoiceType.appointment &&
              invoice.status != InvoiceStatus.cancelled &&
              invoice.status != InvoiceStatus.draft) ...[
            OutlinedButton.icon(
              onPressed: _isSavingInvoice ? null : _showEditInvoiceDialog,
              icon: _isSavingInvoice
                  ? const SizedBox(
                      height: 15,
                      width: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF3867D6),
                side: const BorderSide(color: Color(0xFFD5E1F8)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (canCancel)
            OutlinedButton(
              onPressed: _isCancelling ? null : _cancelInvoice,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC4C4C),
                side: const BorderSide(
                  color: Color(0xFFF0CACA),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
              ),
              child: _isCancelling
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Cancel'),
            ),
          if (canCancel) const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: canCollect && !_isSavingPayment
                  ? _showCollectPaymentDialog
                  : null,
              icon: const Icon(Icons.add_card_rounded),
              label: Text(
                invoice.balanceDue <= 0
                    ? 'Fully paid'
                    : 'Collect payment',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3867D6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SHARED COMPONENTS
  // ============================================================

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF3),
        ),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: const Color(0xFF3867D6),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _statCard(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE9EDF3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF8490A3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool small = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF8490A3),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: small ? 9 : 12,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF39465A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _moneyRow(String label, double amount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF788397),
            ),
          ),
        ),
        Text(
          _currency.format(amount),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _dialogAmountRow(
    String label,
    double amount, {
    bool strong = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  strong ? FontWeight.w900 : FontWeight.w500,
              color: const Color(0xFF596579),
            ),
          ),
        ),
        Text(
          _currency.format(amount),
          style: TextStyle(
            fontSize: strong ? 16 : 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  InputDecoration _dialogInputDecoration({
    required String hint,
    IconData? icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 19),
      filled: true,
      fillColor: const Color(0xFFF7F8FA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E9F0),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E9F0),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF3867D6),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 45,
              color: Color(0xFFB8C0CC),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF788397),
              ),
            ),
            const SizedBox(height: 15),
            FilledButton.icon(
              onPressed: _loadInvoice,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}


class _InvoiceItemDraft {
  final String id;
  final String? referenceId;
  final String itemType;
  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController unitPrice;
  final TextEditingController discount;
  final TextEditingController tax;

  _InvoiceItemDraft({
    required this.id,
    required this.referenceId,
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.discount,
    required this.tax,
  });

  factory _InvoiceItemDraft.fromItem(InvoiceItem item) {
    return _InvoiceItemDraft(
      id: item.id,
      referenceId: item.referenceId,
      itemType: item.itemType,
      description: TextEditingController(text: item.description),
      quantity: TextEditingController(text: item.quantity.toString()),
      unitPrice: TextEditingController(text: item.unitPrice.toStringAsFixed(2)),
      discount: TextEditingController(text: item.discount.toStringAsFixed(2)),
      tax: TextEditingController(text: item.taxPercentage.toStringAsFixed(2)),
    );
  }

  factory _InvoiceItemDraft.newTreatment() {
    return _InvoiceItemDraft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      referenceId: null,
      itemType: 'treatment',
      description: TextEditingController(),
      quantity: TextEditingController(text: '1'),
      unitPrice: TextEditingController(text: '0'),
      discount: TextEditingController(text: '0'),
      tax: TextEditingController(text: '0'),
    );
  }

  void dispose() {
    description.dispose();
    quantity.dispose();
    unitPrice.dispose();
    discount.dispose();
    tax.dispose();
  }
}
