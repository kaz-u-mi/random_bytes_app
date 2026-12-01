import 'package:random_bytes_app/models/models.dart';

/// Result of validating a DFA transition for demonstration / UI feedback.
class TransitionResult {
  final bool isValid;
  final String currentState;
  final String inputAction;
  final String nextState;
  final String message;

  const TransitionResult({
    required this.isValid,
    required this.currentState,
    required this.inputAction,
    required this.nextState,
    required this.message,
  });
}

/// Deterministic Finite Automaton for Random Bytes order statuses.
///
/// States: Order Placed, Confirmed, Preparing, Ready for Pickup, Completed, Cancelled
/// Terminal states: Completed, Cancelled
class OrderStatusDfa {
  OrderStatusDfa._();

  /// δ: transition function — exact allowed edges only.
  static const Map<String, Set<String>> transitions = {
    OrderStatus.orderPlaced: {
      OrderStatus.confirmed,
      OrderStatus.cancelled,
    },
    OrderStatus.confirmed: {
      OrderStatus.preparing,
      OrderStatus.cancelled,
    },
    OrderStatus.preparing: {
      OrderStatus.readyForPickup,
    },
    OrderStatus.readyForPickup: {
      OrderStatus.completed,
    },
    OrderStatus.completed: {},
    OrderStatus.cancelled: {},
  };

  static bool isTerminal(String state) {
    return state == OrderStatus.completed || state == OrderStatus.cancelled;
  }

  static bool canTransition(String current, String next) {
    return transitions[current]?.contains(next) ?? false;
  }

  static List<String> allowedNext(String current) {
    final next = transitions[current];
    if (next == null) return const [];
    return next.toList();
  }

  /// Validates current state + input/action → next state for Automata demos.
  static TransitionResult validateTransition({
    required String currentState,
    required String nextState,
    String? action,
  }) {
    final inputAction = action ?? 'advance_to_$nextState';

    if (!OrderStatus.all.contains(currentState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message: 'Invalid current state "$currentState".',
      );
    }

    if (!OrderStatus.all.contains(nextState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message: 'Invalid next state "$nextState".',
      );
    }

    if (isTerminal(currentState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message:
            '"$currentState" is a terminal state. No further transitions are allowed.',
      );
    }

    if (!canTransition(currentState, nextState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message:
            'Invalid DFA transition: δ($currentState, $inputAction) ≠ $nextState. '
            'Allowed: ${allowedNext(currentState).join(", ")}.',
      );
    }

    return TransitionResult(
      isValid: true,
      currentState: currentState,
      inputAction: inputAction,
      nextState: nextState,
      message:
          'Valid transition: δ($currentState, $inputAction) → $nextState.',
    );
  }

  /// Business rule layered on top of the DFA: Completed requires Paid.
  static TransitionResult validateOrderAdvance({
    required String currentState,
    required String nextState,
    required String paymentStatus,
    String? action,
  }) {
    final dfaResult = validateTransition(
      currentState: currentState,
      nextState: nextState,
      action: action,
    );
    if (!dfaResult.isValid) return dfaResult;

    if (nextState == OrderStatus.completed &&
        paymentStatus != PaymentStatus.paid) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: dfaResult.inputAction,
        nextState: nextState,
        message:
            'Cannot complete order while payment status is "$paymentStatus". '
            'Payment must be Paid before Completing.',
      );
    }

    return dfaResult;
  }

  /// Picks an illegal next order state for Automata demos (if any).
  static String? demoInvalidTarget(String current) {
    final allowed = allowedNext(current).toSet();
    for (final state in OrderStatus.all) {
      if (state != current && !allowed.contains(state)) {
        return state;
      }
    }
    return null;
  }
}
