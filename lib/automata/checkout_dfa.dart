import 'package:random_bytes_app/automata/order_status_dfa.dart';
import 'package:random_bytes_app/models/models.dart';

/// Checkout states (Q).
class CheckoutState {
  static const String browsing = 'Browsing';
  static const String cartReview = 'Cart Review';
  static const String paymentPending = 'Payment Pending';
  static const String confirmed = 'Confirmed';

  static const List<String> all = [browsing, cartReview, paymentPending, confirmed];
}

/// Input symbols (Σ) — the user's actions during checkout.
class CheckoutInput {
  static const String addItem = 'add_item';
  static const String removeItem = 'remove_item';
  static const String reviewCart = 'review_cart';
  static const String backToMenu = 'back_to_menu';
  static const String proceedToPayment = 'proceed_to_payment';
  static const String backToCart = 'back_to_cart';
  static const String submitPayment = 'submit_payment';

  static const List<String> all = [
    addItem,
    removeItem,
    reviewCart,
    backToMenu,
    proceedToPayment,
    backToCart,
    submitPayment,
  ];
}

/// Deterministic Finite Automaton for the customer checkout flow.
///
///   M = (Q, Σ, δ, q0, F)
///   Q  = { Browsing, Cart Review, Payment Pending, Confirmed }
///   Σ  = { add_item, remove_item, review_cart, back_to_menu,
///          proceed_to_payment, back_to_cart, submit_payment }
///   q0 = Browsing
///   F  = { Confirmed }
///
/// δ (every pair not listed is rejected — the order stays where it is):
///   δ(Browsing, add_item)                  = Browsing
///   δ(Browsing, review_cart)               = Cart Review
///   δ(Cart Review, remove_item)            = Cart Review
///   δ(Cart Review, back_to_menu)           = Browsing
///   δ(Cart Review, proceed_to_payment)     = Payment Pending   [guard: cart not empty, all items Available]
///   δ(Payment Pending, back_to_cart)       = Cart Review
///   δ(Payment Pending, submit_payment)     = Confirmed         [guard: payment info complete]
class CheckoutDfa {
  CheckoutDfa._();

  static const String initialState = CheckoutState.browsing;
  static const Set<String> acceptingStates = {CheckoutState.confirmed};

  /// δ: Q × Σ → Q
  static const Map<String, Map<String, String>> transitions = {
    CheckoutState.browsing: {
      CheckoutInput.addItem: CheckoutState.browsing,
      CheckoutInput.reviewCart: CheckoutState.cartReview,
    },
    CheckoutState.cartReview: {
      CheckoutInput.removeItem: CheckoutState.cartReview,
      CheckoutInput.backToMenu: CheckoutState.browsing,
      CheckoutInput.proceedToPayment: CheckoutState.paymentPending,
    },
    CheckoutState.paymentPending: {
      CheckoutInput.backToCart: CheckoutState.cartReview,
      CheckoutInput.submitPayment: CheckoutState.confirmed,
    },
    CheckoutState.confirmed: {},
  };

  static bool isAccepting(String state) => acceptingStates.contains(state);

  static String? delta(String state, String input) => transitions[state]?[input];

  static List<String> allowedInputs(String state) =>
      transitions[state]?.keys.toList() ?? const [];

  /// Runs one step of the DFA. Guards are business rules layered on top:
  ///  - [cart] is checked before proceed_to_payment (empty / Sold items).
  ///  - [soldItems] are names of cart items that are no longer Available.
  ///  - [paymentError] is a non-null message if payment info is incomplete.
  static TransitionResult step({
    required String currentState,
    required String input,
    Cart? cart,
    List<String> soldItems = const [],
    String? paymentError,
  }) {
    TransitionResult reject(String message) => TransitionResult(
      isValid: false,
      currentState: currentState,
      inputAction: input,
      nextState: currentState,
      message: message,
    );

    if (!CheckoutState.all.contains(currentState)) {
      return reject('Invalid checkout state "$currentState".');
    }
    if (isAccepting(currentState)) {
      return reject('Order already Confirmed. No further checkout actions.');
    }

    final next = delta(currentState, input);
    if (next == null) {
      return reject(
        'Invalid DFA transition: δ($currentState, $input) is undefined. '
            'Allowed: ${allowedInputs(currentState).join(", ")}.',
      );
    }

    if (input == CheckoutInput.proceedToPayment) {
      if (cart == null || cart.isEmpty) {
        return reject('Your cart is empty. Add at least one item first.');
      }
      if (soldItems.isNotEmpty) {
        return reject(
          'Cannot check out — already Sold / out of stock: ${soldItems.join(", ")}. '
              'Remove them from your cart first.',
        );
      }
    }

    if (input == CheckoutInput.submitPayment && paymentError != null) {
      return reject(paymentError);
    }

    return TransitionResult(
      isValid: true,
      currentState: currentState,
      inputAction: input,
      nextState: next,
      message: 'δ($currentState, $input) → $next',
    );
  }
}

/// Runs the checkout DFA for one customer session (cart + current state +
/// the trace of every input). The trace is saved with the order so the
/// Automata path can be shown in the order history.
class CheckoutSession {
  final Cart cart = Cart();
  String state = CheckoutDfa.initialState;
  final List<StatusTransitionLog> trace = [];

  TransitionResult apply(
      String input, {
        List<String> soldItems = const [],
        String? paymentError,
      }) {
    final result = CheckoutDfa.step(
      currentState: state,
      input: input,
      cart: cart,
      soldItems: soldItems,
      paymentError: paymentError,
    );

    // Skip accepted self-loops (e.g. adding many items) to keep the log short.
    final isSelfLoop = result.isValid && result.nextState == state;
    if (!isSelfLoop) {
      trace.add(StatusTransitionLog(
        machine: 'checkout',
        from: result.currentState,
        to: result.nextState,
        action: input,
        by: 'customer',
        timestamp: DateTime.now().toIso8601String(),
        accepted: result.isValid,
        message: result.message,
      ));
    }

    if (result.isValid) state = result.nextState;
    return result;
  }

  /// Start a fresh order after a Confirmed checkout.
  void reset() {
    cart.clear();
    trace.clear();
    state = CheckoutDfa.initialState;
  }
}