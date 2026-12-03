import 'package:random_bytes_app/automata/order_status_dfa.dart';
import 'package:random_bytes_app/models/models.dart';

/// Deterministic Finite Automaton for payment status.
///
/// States: Unpaid, Awaiting Confirmation, Paid
/// Terminal state: Paid
///
/// Transitions:
///   Unpaid → Awaiting Confirmation | Paid
///   Awaiting Confirmation → Paid
class PaymentStatusDfa {
  PaymentStatusDfa._();

  static const Map<String, Set<String>> transitions = {
    PaymentStatus.unpaid: {
      PaymentStatus.awaitingConfirmation,
      PaymentStatus.paid,
    },
    PaymentStatus.awaitingConfirmation: {
      PaymentStatus.paid,
    },
    PaymentStatus.paid: {},
  };

  static bool isTerminal(String state) => state == PaymentStatus.paid;

  static bool canTransition(String current, String next) {
    return transitions[current]?.contains(next) ?? false;
  }

  static List<String> allowedNext(String current) {
    return transitions[current]?.toList() ?? const [];
  }

  static TransitionResult validateTransition({
    required String currentState,
    required String nextState,
    String? action,
  }) {
    final inputAction = action ?? 'payment_to_$nextState';

    if (!PaymentStatus.all.contains(currentState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message: 'Invalid payment current state "$currentState".',
      );
    }

    if (!PaymentStatus.all.contains(nextState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message: 'Invalid payment next state "$nextState".',
      );
    }

    if (isTerminal(currentState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message:
            '"$currentState" is a terminal payment state. No further transitions are allowed.',
      );
    }

    if (!canTransition(currentState, nextState)) {
      return TransitionResult(
        isValid: false,
        currentState: currentState,
        inputAction: inputAction,
        nextState: nextState,
        message:
            'Invalid payment DFA transition: δ($currentState, $inputAction) ≠ $nextState. '
            'Allowed: ${allowedNext(currentState).join(", ")}.',
      );
    }

    return TransitionResult(
      isValid: true,
      currentState: currentState,
      inputAction: inputAction,
      nextState: nextState,
      message:
          'Valid payment transition: δ($currentState, $inputAction) → $nextState.',
    );
  }

  /// Picks an illegal next state for Automata demos (if any).
  static String? demoInvalidTarget(String current) {
    final allowed = allowedNext(current).toSet();
    for (final state in PaymentStatus.all) {
      if (state != current && !allowed.contains(state)) {
        return state;
      }
    }
    return null;
  }
}
