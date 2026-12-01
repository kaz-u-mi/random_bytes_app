import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:random_bytes_app/models/models.dart';

/// Simulated GCash / QR Ph payment confirmation for the school project demo.
class SimulatedPaymentScreen extends StatelessWidget {
  final String paymentMethod;
  final String orderId;
  final String totalDisplay;
  final VoidCallback onConfirmed;

  const SimulatedPaymentScreen({
    super.key,
    required this.paymentMethod,
    required this.orderId,
    required this.totalDisplay,
    required this.onConfirmed,
  });

  static const Color softPink = Color(0xFFFDE2E4);
  static const Color primaryPurple = Color(0xFFB8A2D6);

  bool get _isGCash => paymentMethod == PaymentMethod.gcash;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: primaryPurple),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Text(
          _isGCash ? 'GCASH PAYMENT' : 'QR PH PAYMENT',
          style: GoogleFonts.pressStart2p(fontSize: 11, color: primaryPurple),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: softPink.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _isGCash ? Icons.account_balance_wallet_outlined : Icons.qr_code_2,
                            size: 72,
                            color: primaryPurple,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _isGCash
                                ? 'Simulated GCash Checkout'
                                : 'Simulated QR Ph Checkout',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'This is a demo payment screen for the Automata project. No real money is transferred.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _infoRow('Order ID', '#$orderId'),
                    _infoRow('Amount', totalDisplay),
                    _infoRow('Method', paymentMethod),
                    _infoRow('Status', PaymentStatus.awaitingConfirmation),
                    const SizedBox(height: 24),
                    if (_isGCash) ...[
                      Text(
                        'Instructions',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _bullet('Open your GCash app (simulated).'),
                      _bullet('Send $totalDisplay to Random Bytes Store.'),
                      _bullet('Tap Confirm Payment below to mark as Paid.'),
                    ] else ...[
                      Text(
                        'Scan QR Code',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            border: Border.all(color: primaryPurple, width: 2),
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.white,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.qr_code, size: 100, color: primaryPurple),
                              Text(
                                'DEMO QR',
                                style: GoogleFonts.pressStart2p(
                                  fontSize: 8,
                                  color: primaryPurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _bullet('Scan this demo QR with your banking app.'),
                      _bullet('Tap Confirm Payment to complete the simulation.'),
                    ],
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    onConfirmed();
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryPurple,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    'CONFIRM PAYMENT',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(color: Colors.black45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.poppins(color: Colors.black54)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13))),
        ],
      ),
    );
  }
}
