import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/sync_service.dart';
import '../services/database_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.autoExpandTts = false});

  final bool autoExpandTts;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isSyncing = false;
  String? _lastSyncTime;
  bool _isTtsExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    if (widget.autoExpandTts) {
      _isTtsExpanded = true;
    }
  }

  Future<void> _loadSettings() async {
    final lastSync = await SyncService.instance.getLastSyncTime();

    if (mounted) {
      setState(() {
        _lastSyncTime = lastSync?.toString();
      });
    }
  }

  Future<void> _syncData() async {
    setState(() {
      _isSyncing = true;
    });

    try {
      await SyncService.instance.syncData();

      final now = DateTime.now();
      await SyncService.instance.setLastSyncTime(now);

      if (mounted) {
        setState(() {
          _lastSyncTime = now.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('数据同步成功')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('同步失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 语音播报设置
          Card(
            child: Column(
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _isTtsExpanded = !_isTtsExpanded;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '语音播报',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          _isTtsExpanded ? Icons.expand_less : Icons.expand_more,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isTtsExpanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Consumer<AppProvider>(
                      builder: (context, appProvider, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              title: const Text('开启语音播报'),
                              value: appProvider.ttsEnabled,
                              onChanged: (value) async {
                                await appProvider.setTtsEnabled(value);
                              },
                              activeColor: Colors.blue,
                            ),
                            if (appProvider.ttsEnabled) ...[
                              const Divider(),
                              SwitchListTile(
                                title: const Text('播报百米桩号'),
                                value: appProvider.ttsAnnounceStake,
                                onChanged: (value) async {
                                  await appProvider.setTtsAnnounceStake(value);
                                },
                                activeColor: Colors.blue,
                              ),
                              SwitchListTile(
                                title: const Text('播报周边设施'),
                                value: appProvider.ttsAnnounceFacility,
                                onChanged: (value) async {
                                  await appProvider.setTtsAnnounceFacility(value);
                                },
                                activeColor: Colors.blue,
                              ),
                              const Divider(),
                              const SizedBox(height: 8),
                              const Text('播报距离'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [50, 100, 150, 200].map((distance) {
                                  return ChoiceChip(
                                    label: Text('${distance}米'),
                                    selected: appProvider.ttsAnnounceDistance == distance,
                                    onSelected: (selected) async {
                                      if (selected) {
                                        await appProvider.setTtsAnnounceDistance(distance);
                                      }
                                    },
                                    selectedColor: Colors.blue[100],
                                    labelStyle: TextStyle(
                                      color: appProvider.ttsAnnounceDistance == distance ? Colors.blue[900] : Colors.black,
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),
                              const Text('播报音量'),
                              const SizedBox(height: 8),
                              Slider(
                                value: appProvider.ttsVolume,
                                min: 0.0,
                                max: 1.0,
                                divisions: 10,
                                label: '${(appProvider.ttsVolume * 100).round()}%',
                                onChanged: (value) async {
                                  await appProvider.setTtsVolume(value);
                                },
                                activeColor: Colors.blue,
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 数据同步
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '数据同步',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSyncing ? null : _syncData,
                      child: _isSyncing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('同步数据'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '服务器: ${SyncService.defaultServerUrl}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  Text(
                    '最后同步: ${_lastSyncTime ?? '从未同步'}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '数据统计',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder(
                    future: _getStats(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        final stats = snapshot.data as Map<String, int>;
                        return Column(
                          children: [
                            _statItem('隧道', stats['tunnels'] ?? 0),
                            _statItem('线路', stats['routes'] ?? 0),
                            _statItem('百米桩', stats['stakes'] ?? 0),
                            _statItem('设施', stats['facilities'] ?? 0),
                            _statItem('设施名称', stats['facilityTypes'] ?? 0),
                          ],
                        );
                      } else {
                        return const CircularProgressIndicator();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '关于',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text('隧道养护定位系统 v1.0'),
                  SizedBox(height: 8),
                  Text('© 2026 隧道养护系统'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            count.toString(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, int>> _getStats() async {
    final tunnels = await DatabaseService.instance.getAllTunnels();
    final routes = await DatabaseService.instance.getAllRoutes();
    final stakes = await DatabaseService.instance.getAllStakes();
    final facilities = await DatabaseService.instance.getAllFacilities();
    final facilityTypes = await DatabaseService.instance.getAllFacilityTypes();

    return {
      'tunnels': tunnels.length,
      'routes': routes.length,
      'stakes': stakes.length,
      'facilities': facilities.length,
      'facilityTypes': facilityTypes.length,
    };
  }
}