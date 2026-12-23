import 'package:flutter/material.dart';
import 'package:mobile_companion_app/core/widgets/action_card.dart';
import 'package:mobile_companion_app/core/widgets/feedback/confirmation_dialog.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_error.dart';
import 'package:mobile_companion_app/features/gateway/models/connection_failure.dart';
import 'package:mobile_companion_app/features/simulator/state/simulator_controller.dart';
import 'package:provider/provider.dart';

class SimulatorCard extends StatefulWidget {
  const SimulatorCard({
    super.key,
    required this.ensureConnected,
    this.onStarted,
  });

  final Future<bool> Function() ensureConnected;
  final VoidCallback? onStarted;
  @override
  State<SimulatorCard> createState() => _SimulatorCardState();
}

class _SimulatorCardState extends State<SimulatorCard> {
  bool _isConnecting = false;
  String? _connectionError;

  Future<void> _start(SimulatorController controller) async {
    final confirmed = await showConfirmationDialog(
      context,
      type: DialogType.warning,
      title: 'Start simulation?',
      description:
      'The gateway will send simulated signals. Do not start it while '
          'the gateway is connected to a real machine.',
      confirmLabel: 'Start',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isConnecting = true;
      _connectionError = null;
    });

    String? connectionError;
    try {
      if (await widget.ensureConnected()) {
        await controller.setEnabled(true);
        if (mounted && controller.errorMessage == null) {
          widget.onStarted?.call();
        }
      } else {
        connectionError =
        'Connect to a gateway first, then start the simulation.';
      }
    } catch (error) {
      connectionError = ConnectionFailure.fromError(error).message;
    }

    if (!mounted) return;
    setState(() {
      _isConnecting = false;
      _connectionError = connectionError;
    });
  }

  String _subtitle(SimulatorController controller, bool isBusy) {
    if (isBusy) return 'Please wait...';
    if (!controller.isSupported) return 'Not supported by this gateway';

    final status = controller.status;
    if (status == null || !status.enabled) {
      return 'Start a simulation without a real machine';
    }
    if (!status.running) return 'On, but not sending data';

    return 'Running: ${status.scenario ?? 'unknown scenario'}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SimulatorController?>();
    if (controller == null) return const SizedBox.shrink();

    final status = controller.status;
    final isOn = status?.enabled ?? false;
    final isBusy = _isConnecting || controller.isBusy;
    final errorMessage =
        (status == null ? _connectionError : null) ?? controller.errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ActionCard(
          icon: isOn ? Icons.stop_circle_outlined : Icons.science_outlined,
          title: isOn ? 'Stop simulation' : 'Simulated data',
          subtitle: _subtitle(controller, isBusy),
          onTap: isBusy || !controller.isSupported
              ? null
              : () => isOn ? controller.setEnabled(false) : _start(controller),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 12),
          InlineError(message: errorMessage),
        ],
      ],
    );
  }
}