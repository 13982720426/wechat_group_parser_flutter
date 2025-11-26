import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:wechat_group_parser_flutter/services/wechat_service.dart';
import 'package:wechat_group_parser_flutter/services/clipboard_service.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final TextEditingController _linkController = TextEditingController();
  final WechatService _wechatService = WechatService();

  Map<String, dynamic>? _resultData;
  Map<String, dynamic>? _rawResponseData; // 存储原始响应数据
  String? _errorMessage;
  bool _isLoading = false;
  bool _showRawData = false;

  // 解析微信加群链接
  Future<void> _parseLink() async {
    final link = _linkController.text.trim();

    if (link.isEmpty) {
      setState(() {
        _errorMessage = '请输入微信加群链接';
        _rawResponseData = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _resultData = null;
      _rawResponseData = null;
    });

    try {
      final result = await _wechatService.parseAndFetchChatRoomInfo(link);

      setState(() {
        _resultData = result;
        _rawResponseData = result; // 保存原始响应数据
        _errorMessage = null;
        _isLoading = false;
        _showRawData = false;
      });
    } catch (e) {
      setState(() {
        _resultData = null;
        _errorMessage = '解析失败';

        // 尝试提取和保存原始响应数据
        try {
          String errorStr = e.toString();
          // 简单地尝试提取JSON部分
          if (errorStr.contains('{') && errorStr.contains('}')) {
            final startIndex = errorStr.indexOf('{');
            final endIndex = errorStr.lastIndexOf('}') + 1;
            if (startIndex >= 0 && endIndex > startIndex) {
              String jsonStr = errorStr.substring(startIndex, endIndex);
              _rawResponseData = jsonDecode(jsonStr) as Map<String, dynamic>;
            }
          }
        } catch (_) {
          // 如果解析失败，保存错误字符串作为原始数据
          _rawResponseData = {'error': e.toString()};
        }

        _isLoading = false;
      });
    }
  }

  // 复制文本到剪贴板
  void _copyToClipboard(String text, String message) {
    ClipboardService.copyToClipboard(text, context, message);
  }

  // 从剪贴板粘贴内容到输入框
  void _pasteFromClipboard() async {
    // 清除之前的数据
    setState(() {
      _resultData = null;
      _errorMessage = null;
      _rawResponseData = null;
      _showRawData = false;
    });

    // 从剪贴板粘贴内容
    await ClipboardService.pasteFromClipboardToController(
        _linkController, context);

    // 如果输入框不为空，则自动调用parseLink方法
    if (_linkController.text.trim().isNotEmpty) {
      _parseLink();
    }
  }

  // 复制完整的原始响应数据
  void _copyRawData() {
    if (_rawResponseData != null) {
      final rawJson =
          const JsonEncoder.withIndent('  ').convert(_rawResponseData);
      _copyToClipboard(rawJson, '原始数据已复制到剪贴板');
    }
  }

  // 格式化结果数据用于展示
  Map<String, dynamic> _formatResultData(Map<String, dynamic> data) {
    final Map<String, dynamic> formattedData = {};

    // 检查是否有嵌套的data对象
    final apiData = data.containsKey('data') ? data['data'] : data;
    // 从roomInfo对象中提取信息
    final roomInfo = apiData.containsKey('roomInfo') ? apiData['roomInfo'] : {};

    // 提取关键信息
    formattedData['roomTopic'] = roomInfo['roomTopic'] ?? '未知群组名称';
    formattedData['roomHeadimg'] = roomInfo['roomHeadimg'] ?? '';
    formattedData['roomSize'] = roomInfo['roomMembercount'] ?? '未知';
    formattedData['headimg'] = apiData['headimg'] ?? '';

    return formattedData;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('微信加群链接解析器'),
        backgroundColor: Colors.green[700],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 输入区域
            _buildInputSection(),
            SizedBox(height: 20),

            // 错误信息展示 - 简化版本
            if (_errorMessage != null) _buildErrorSection(),

            // 加载指示器
            if (_isLoading) _buildLoadingSection(),

            // 结果展示区域
            if (_resultData != null) _buildResultSection(),
          ],
        ),
      ),
    );
  }

  // 构建输入区域
  Widget _buildInputSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '微信加群链接解析',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _linkController,
          decoration: InputDecoration(
            labelText: '请输入微信加群链接',
            border: const OutlineInputBorder(),
            hintText: '例如: https://wx.qq.com/xxx?xxx=xxx',
            suffixIcon: IconButton(
              icon: const Icon(Icons.paste),
              onPressed: _pasteFromClipboard,
              tooltip: '从剪贴板粘贴',
            ),
          ),
          maxLines: 1,
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _parseLink,
                child: Text('解析链接'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  padding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  _linkController.clear();
                  setState(() {
                    _resultData = null;
                    _errorMessage = null;
                    _rawResponseData = null;
                    _showRawData = false;
                  });
                },
                child: Text('清空并解析新链接'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  padding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 构建错误信息区域 - 简化版本，只显示原始数据
  Widget _buildErrorSection() {
    return Card(
      color: Colors.red.shade50,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '解析失败',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 16),

            // 原始数据展示
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _showRawData = !_showRawData;
                });
              },
              child: Text(_showRawData ? '隐藏原始数据' : '查看原始响应'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[700],
              ),
            ),

            if (_showRawData && _rawResponseData != null)
              Container(
                margin: EdgeInsets.only(top: 16),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '原始响应数据:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectableText(
                        const JsonEncoder.withIndent('  ')
                            .convert(_rawResponseData),
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                        enableInteractiveSelection: true,
                        toolbarOptions: ToolbarOptions(
                          copy: true,
                          selectAll: true,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _copyRawData,
                      child: Text('复制原始数据'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 构建加载指示器
  Widget _buildLoadingSection() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: const Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('正在解析链接，请稍候...'),
        ],
      ),
    );
  }

  // 构建结果展示区域
  Widget _buildResultSection() {
    final formattedData = _formatResultData(_resultData!);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 群聊基本信息
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '解析结果',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.green[700],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy_all),
                  onPressed: _copyRawData,
                  tooltip: '复制完整原始数据',
                ),
              ],
            ),

            // 群组信息
            _buildResultRowWithCopy(
                '群组名称:',
                formattedData['roomTopic'] +
                    '（' +
                    formattedData['roomSize'].toString() +
                    '人）',
                copyValue: formattedData['roomTopic']),

            // 群头像展示
            if (formattedData['roomHeadimg'].isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '群头像:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      formattedData['roomHeadimg'],
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 100,
                          height: 100,
                          color: Colors.grey[200],
                          child: const Icon(Icons.error, color: Colors.red),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: 8),
                  _buildResultRowWithCopy(
                      '群头像链接:', formattedData['roomHeadimg']),
                ],
              )
            else
              _buildResultRow('群头像:', '不可用或未提供'),

            // 原始数据展示
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _showRawData = !_showRawData;
                });
              },
              child: Text(_showRawData ? '隐藏原始数据' : '查看原始数据'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[700],
              ),
            ),

            if (_showRawData && _rawResponseData != null)
              Container(
                margin: EdgeInsets.only(top: 16),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '原始数据（支持文本选中和复制）:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectableText(
                        const JsonEncoder.withIndent('  ')
                            .convert(_rawResponseData),
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                        enableInteractiveSelection: true,
                        toolbarOptions: ToolbarOptions(
                          copy: true,
                          selectAll: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 构建结果行（带复制功能）
  Widget _buildResultRowWithCopy(
    String label,
    String value, {
    String? copyValue,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: Icon(Icons.copy),
                iconSize: 16,
                onPressed: () {
                  _copyToClipboard(copyValue ?? value, '$label 已复制到剪贴板');
                },
                tooltip: '复制此内容',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 构建结果行（不带复制功能）
  Widget _buildResultRow(String label, String value) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
