import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/automata/checkout_dfa.dart';
import 'package:random_bytes_app/models/models.dart';
import 'package:random_bytes_app/screens/order_ticket_screen.dart';
import 'package:random_bytes_app/services/database_service.dart';

/// Checkout flow driven by the Checkout DFA:
/// Browsing → Cart Review → Payment Pending → Confirmed
class CheckoutScreen extends StatefulWidget {
  final CheckoutSession session;

  const CheckoutScreen({super.key, required this.session});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.displayName ?? '');
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  String? _selectedPayment;
  bool _isBusy = false;
  String? _dfaMessage;
  bool _dfaMessageIsError = false;

  static const Color softPink = Color(0xFFFDE2E4);
  static const Color primaryPurple = Color(0xFFB8A2D6);
  static const Color bgGray = Color(0xFFF8F9FA);

  CheckoutSession get session => widget.session;
  Cart get cart => session.cart;

  @override
  void initState() {
    super.initState();
    // Opening the cart = input "review_cart": Browsing → Cart Review
    if (session.state == CheckoutState.browsing) {
      final r = session.apply(CheckoutInput.reviewCart);
      _dfaMessage = r.message;
      _dfaMessageIsError = !r.isValid;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _refController.dispose();
    super.dispose();
  }

  /// Feeds one input to the DFA and shows the result.
  bool _run(String input,
      {List<String> soldItems = const [], String? paymentError}) {
    final r = session.apply(input,
        soldItems: soldItems, paymentError: paymentError);
    _dfaMessage = r.message;
    _dfaMessageIsError = !r.isValid;
    if (mounted) setState(() {});
    return r.isValid;
  }

  void _handleBack() {
    if (_isBusy) return;
    if (session.state == CheckoutState.paymentPending) {
      _run(CheckoutInput.backToCart); // Payment Pending → Cart Review
      return;
    }
    if (session.state == CheckoutState.cartReview) {
      session.apply(CheckoutInput.backToMenu); // Cart Review → Browsing
    }
    Navigator.pop(context);
  }

  void _removeOne(CartItem item) {
    if (_run(CheckoutInput.removeItem)) {
      setState(() => cart.decrease(item.sku));
    }
  }

  void _removeAll(CartItem item) {
    if (_run(CheckoutInput.removeItem)) {
      setState(() => cart.remove(item.sku));
    }
  }

  Future<void> _proceedToPayment() async {
    setState(() => _isBusy = true);
    final sold = cart.isEmpty
        ? <String>[]
        : await DatabaseService.findSoldItems(cart);
    if (!mounted) return;
    setState(() => _isBusy = false);
    _run(CheckoutInput.proceedToPayment, soldItems: sold);
  }

  String? _paymentError() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return 'Please fill out all required fields.';
    }
    if (_selectedPayment == null) return 'Please select a payment method.';
    if (PaymentMethod.isEWallet(_selectedPayment!) &&
        _refController.text.trim().isEmpty) {
      return 'Enter your $_selectedPayment reference number.';
    }
    return null;
  }

  Future<void> _placeOrder() async {
    final error = _paymentError();

    // Check the guard first without changing state.
    final preview = CheckoutDfa.step(
      currentState: session.state,
      input: CheckoutInput.submitPayment,
      cart: cart,
      paymentError: error,
    );
    if (!preview.isValid) {
      _run(CheckoutInput.submitPayment, paymentError: error); // logs rejection
      return;
    }

    setState(() => _isBusy = true);

    final confirmLog = StatusTransitionLog(
      machine: 'checkout',
      from: preview.currentState,
      to: preview.nextState,
      action: CheckoutInput.submitPayment,
      by: 'customer',
      timestamp: DateTime.now().toIso8601String(),
      accepted: true,
      message: preview.message,
    );

    try {
      final order = await DatabaseService.placeOrder(
        cart: cart,
        customer: _nameController.text.trim(),
        course: _courseController.text.trim(),
        paymentMethod: _selectedPayment!,
        referenceNumber: _refController.text.trim(),
        checkoutLogs: [...session.trace, confirmLog],
      );

      session.apply(CheckoutInput.submitPayment); // Payment Pending → Confirmed
      session.reset(); // new empty cart, back to Browsing for next order

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OrderTicketScreen(order: order)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      // Something became Sold while paying → go back to Cart Review.
      _run(CheckoutInput.backToCart);
      setState(() {
        _dfaMessage = 'Order not placed. $msg';
        _dfaMessageIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inPayment = session.state == CheckoutState.paymentPending;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: primaryPurple),
            onPressed: _handleBack,
          ),
          title: Text(inPayment ? 'PAYMENT' : 'MY CART',
              style:
              GoogleFonts.pressStart2p(fontSize: 14, color: primaryPurple)),
          centerTitle: true,
        ),
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.all(25),
              children: [
                _dfaStepper(),
                if (_dfaMessage != null) ...[
                  const SizedBox(height: 10),
                  _dfaBanner(),
                ],
                const SizedBox(height: 20),
                _orderSummary(editable: !inPayment),
                const SizedBox(height: 20),
                if (inPayment) _paymentForm() else _cartReviewActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- DFA indicator ----------

  Widget _dfaStepper() {
    const states = CheckoutState.all;
    final current = states.indexOf(session.state);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgGray,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Checkout DFA — current state: ${session.state}',
              style: GoogleFonts.poppins(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: Colors.black54)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (int i = 0; i < states.length; i++) ...[
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: i == current
                        ? primaryPurple
                        : i < current
                        ? primaryPurple.withValues(alpha: 0.18)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: primaryPurple.withValues(alpha: 0.4)),
                  ),
                  child: Text(states[i],
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: i == current
                            ? Colors.white
                            : i < current
                            ? primaryPurple
                            : Colors.black38,
                      )),
                ),
                if (i < states.length - 1)
                  const Icon(Icons.arrow_forward,
                      size: 14, color: Colors.black26),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _dfaBanner() {
    final color = _dfaMessageIsError ? Colors.redAccent : Colors.green;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(_dfaMessageIsError ? Icons.error_outline : Icons.check_circle,
              size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_dfaMessage!,
                style: GoogleFonts.poppins(fontSize: 12, color: color)),
          ),
        ],
      ),
    );
  }

  // ---------- Cart Review ----------

  Widget _orderSummary({required bool editable}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Order Summary',
            style:
            GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 15),
        if (cart.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Your cart is empty!', style: GoogleFonts.poppins()),
            ),
          )
        else
          ...cart.items.map((item) => _cartRow(item, editable)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: bgGray,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              _totalRow('Total Items:', '${cart.totalQuantity}'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Amount:',
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('₱${cart.total.toStringAsFixed(2)}',
                      style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: primaryPurple)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _totalRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.poppins(color: Colors.black54)),
        Text(value, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _cartRow(CartItem item, bool editable) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: softPink),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: softPink.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.cookie_outlined, color: primaryPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                Text(
                    '₱${item.unitPrice.toStringAsFixed(2)} × ${item.quantity} = '
                        '₱${item.lineTotal.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
          if (editable) ...[
            IconButton(
              tooltip: 'Remove one',
              icon: const Icon(Icons.remove_circle_outline,
                  color: primaryPurple, size: 20),
              onPressed: _isBusy ? null : () => _removeOne(item),
            ),
            IconButton(
              tooltip: 'Remove item',
              icon: const Icon(Icons.delete_outline,
                  color: Colors.redAccent, size: 20),
              onPressed: _isBusy ? null : () => _removeAll(item),
            ),
          ] else
            Text('x${item.quantity}',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _cartReviewActions() {
    return Column(
      children: [
        _primaryButton(
          label: 'PROCEED TO PAYMENT',
          onPressed: (cart.isEmpty || _isBusy) ? null : _proceedToPayment,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _isBusy ? null : _handleBack,
          child: Text('Add more snacks',
              style: GoogleFonts.poppins(color: primaryPurple)),
        ),
      ],
    );
  }

  // ---------- Payment Pending ----------

  Widget _paymentForm() {
    final isEWallet =
        _selectedPayment != null && PaymentMethod.isEWallet(_selectedPayment!);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Customer Information',
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _textField(_nameController, 'Full Name', Icons.person),
          const SizedBox(height: 12),
          _textField(_courseController, 'Course & Year', Icons.school),
          const Divider(height: 40),
          Text('Payment Method',
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _paymentOption(PaymentMethod.cash, Icons.payments_outlined,
              'Pay the seller upon pickup'),
          _paymentOption(PaymentMethod.gcash,
              Icons.account_balance_wallet_outlined,
              'Send via GCash, then enter the reference number'),
          _paymentOption(PaymentMethod.maya, Icons.account_balance_outlined,
              'Send via Maya, then enter the reference number'),
          if (isEWallet) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: softPink.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '1. Send ₱${cart.total.toStringAsFixed(2)} to the Random Bytes '
                    '$_selectedPayment account posted at the booth.\n'
                    '2. Copy the reference number from your $_selectedPayment receipt.\n'
                    '3. Enter it below. The seller will verify it before marking you Paid.',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            _textField(
              _refController,
              '$_selectedPayment Reference Number',
              Icons.confirmation_number_outlined,
              validator: (val) {
                final v = (val ?? '').trim();
                if (v.isEmpty) return 'Reference number is required';
                if (v.length < 6) return 'Reference number looks too short';
                return null;
              },
            ),
          ],
          const SizedBox(height: 25),
          _primaryButton(
            label: 'PLACE ORDER',
            onPressed: _isBusy ? null : _placeOrder,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _isBusy ? null : _handleBack,
              child: Text('Back to Cart Review',
                  style: GoogleFonts.poppins(color: Colors.black45)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({required String label, VoidCallback? onPressed}) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          elevation: 0,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: _isBusy
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: Colors.white),
        )
            : Text(label,
            style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
      ),
    );
  }

  Widget _paymentOption(String method, IconData icon, String subtitle) {
    final selected = _selectedPayment == method;
    return GestureDetector(
      onTap: () => setState(() => _selectedPayment = method),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? softPink.withValues(alpha: 0.55) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? primaryPurple : softPink,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: primaryPurple),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: Colors.black45)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: primaryPurple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
      TextEditingController controller,
      String label,
      IconData icon, {
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.poppins(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: primaryPurple),
        filled: true,
        fillColor: softPink.withValues(alpha: 0.2),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      validator: validator ??
              (val) {
            if (val == null || val.trim().isEmpty) return 'Required field';
            return null;
          },
    );
  }
}