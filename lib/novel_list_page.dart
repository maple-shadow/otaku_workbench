import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'upload_page.dart';

class NovelListPage extends StatefulWidget {
  const NovelListPage({super.key});

  @override
  State<NovelListPage> createState() => _NovelListPageState();
}

class NovelInfo {
  final String novelId;
  final String title;
  final String description;
  final int totalChapters;
  final String fileDirectory;

  NovelInfo({
    required this.novelId,
    required this.title,
    required this.description,
    required this.totalChapters,
    required this.fileDirectory,
  });

  factory NovelInfo.fromJson(Map<String, dynamic> json) {
    // 尝试多种可能的字段名来获取novelId
    String novelId = json['novelId'] ?? 
                     json['novelid'] ?? 
                     json['id'] ?? 
                     json['title'] ?? // 如果novelId不存在，使用title作为fallback
                     '';
    
    // 如果novelId仍然为空，尝试从fileDirectory获取
    if (novelId.isEmpty) {
      novelId = json['fileDirectory'] ?? json['file_directory'] ?? '';
    }
    
    return NovelInfo(
      novelId: novelId,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      totalChapters: json['totalChapters'] ?? json['total_chapters'] ?? 0,
      fileDirectory: json['fileDirectory'] ?? json['file_directory'] ?? '',
    );
  }
}

class _NovelListPageState extends State<NovelListPage> {
  List<NovelInfo> _novels = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchNovels();
  }

  Future<void> _fetchNovels() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse('http://localhost:8080/api/novels'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        
        // 调试：打印API响应数据
        print('API响应数据: $jsonList');
        
        setState(() {
          _novels = jsonList.map((json) => NovelInfo.fromJson(json)).toList();
          _isLoading = false;
        });
        
        // 调试：打印novelId值
        for (var novel in _novels) {
          print('小说标题: ${novel.title}, novelId: ${novel.novelId}');
        }
      } else if (response.statusCode == 404) {
        setState(() {
          _novels = [];
          _isLoading = false;
          _errorMessage = '没有找到任何小说';
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = '获取小说列表失败: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = '网络错误: $e';
      });
    }
  }

  Future<void> _deleteNovel(String novelId) async {
    // 检查novelId是否为空
    if (novelId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('小说ID为空，无法删除'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      // 对novelId进行URL编码，处理特殊字符
      final encodedNovelId = Uri.encodeComponent(novelId);
      final url = 'http://localhost:8080/api/novel/$encodedNovelId';
      
      final response = await http.delete(
        Uri.parse(url),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          // 删除成功后刷新列表
          _fetchNovels();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('小说删除成功'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('删除失败: ${jsonResponse['message']}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('删除失败: ${response.statusCode}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('删除出错: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showDeleteDialog(String novelId, String novelTitle) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('确认删除'),
          content: Text('确定要删除小说"$novelTitle"吗？此操作不可恢复。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteNovel(novelId);
              },
              child: Text('删除', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('小说管理'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchNovels,
            tooltip: '刷新列表',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('加载中...'),
                ],
              ),
            )
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage,
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchNovels,
                        child: Text('重试'),
                      ),
                    ],
                  ),
                )
              : _novels.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.book_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            '暂无小说',
                            style: TextStyle(color: Colors.grey, fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '点击下方按钮上传第一本小说',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _novels.length,
                      itemBuilder: (context, index) {
                        final novel = _novels[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.book,
                                color: Colors.deepPurple,
                                size: 30,
                              ),
                            ),
                            title: Text(
                              novel.title,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  novel.description.isNotEmpty ? novel.description : '暂无描述',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '章节数: ${novel.totalChapters}',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                ),
                              ],
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert),
                              onSelected: (value) {
                                if (value == 'delete') {
                                  _showDeleteDialog(novel.novelId, novel.title);
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('删除小说'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => UploadPage(
              onUploadSuccess: () {
                // 上传成功后返回并刷新列表
                Navigator.pop(context);
                _fetchNovels();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('小说上传成功！'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            )),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('上传小说'),
        backgroundColor: Colors.deepPurple,
      ),
    );
  }
}