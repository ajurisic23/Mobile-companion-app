import 'package:flutter/material.dart';
import 'package:mobile_companion_app/features/alerts/screens/alert_rules_tab.dart';
import 'package:mobile_companion_app/features/alerts/screens/alerts_history_tab.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Manage alerts & alert rules',
            style: textTheme.titleLarge,
          ),
          const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.history),
                text: 'History',
              ),
              Tab(
                icon: Icon(Icons.tune),
                text: 'Rules',
              ),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                AlertsHistoryTab(),
                AlertRulesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}