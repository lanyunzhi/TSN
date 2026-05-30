import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/route.dart' as TunnelRoute;
import '../models/tunnel.dart';

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    if (appProvider.tunnels.isEmpty) {
      await appProvider.loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('选择线路'),
        actions: [
          Consumer<AppProvider>(
            builder: (context, appProvider, _) {
              return TextButton.icon(
                onPressed: () {
                  appProvider.setAutoRouteMode(true);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.auto_mode, color: Colors.white),
                label: const Text(
                  '自动匹配',
                  style: TextStyle(color: Colors.white),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, appProvider, _) {
          if (appProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (appProvider.routes.isEmpty) {
            return const Center(
              child: Text('暂无线路数据，请先同步数据'),
            );
          }

          // 按隧道分组
          final Map<String, List<TunnelRoute.Route>> routeMap = {};
          for (var route in appProvider.routes) {
            if (!routeMap.containsKey(route.tunnelId)) {
              routeMap[route.tunnelId] = [];
            }
            routeMap[route.tunnelId]!.add(route);
          }

          return ListView.builder(
            itemCount: routeMap.keys.length,
            itemBuilder: (context, index) {
              final tunnelId = routeMap.keys.elementAt(index);
              final routes = routeMap[tunnelId]!;
              Tunnel? tunnel;
              try {
                tunnel = appProvider.tunnels.firstWhere((t) => t.id == tunnelId);
              } catch (e) {
                tunnel = null;
              }

              return ExpansionTile(
                initiallyExpanded: true,
                title: Text(tunnel?.name ?? tunnelId),
                children: routes.map((route) {
                  final isSelected = appProvider.selectedRoute?.id == route.id;
                  return ListTile(
                    leading: isSelected
                        ? const Icon(Icons.check_circle, color: Colors.blue)
                        : const Icon(Icons.radio_button_unchecked),
                    title: Text(route.routeName),
                    subtitle: Text(
                        '${route.routeCode} | ${route.startStation} - ${route.endStation}米'),
                    onTap: () {
                      Navigator.of(context).pop(route);
                    },
                  );
                }).toList(),
              );
            },
          );
        },
      ),
    );
  }
}
