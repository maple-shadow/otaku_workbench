import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

class UploadPage extends StatefulWidget {
  final VoidCallback? onUploadSuccess;

  const UploadPage({super.key, this.onUploadSuccess});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  Uint8List? _fileBytes;
  String _fileName = '';
  bool _isUploading = false;
  String _uploadStatus = '';
  Color _statusColor = Colors.grey;

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.name.isNotEmpty) {
        setState(() {
          _fileName = result.files.single.name;
          _fileBytes = result.files.single.bytes;
          _uploadStatus = '已选择文件: $_fileName';
          _statusColor = Colors.blue;
        });
      }
    } catch (e) {
      setState(() {
        _uploadStatus = '选择文件时出错: $e';
        _statusColor = Colors.red;
      });
    }
  }

  Future<void> _uploadFile() async {
    if (_fileBytes == null) {
      setState(() {
        _uploadStatus = '请先选择文件';
        _statusColor = Colors.red;
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadStatus = '正在上传...';
      _statusColor = Colors.orange;
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://localhost:8080/api/upload/novel'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _fileBytes!,
          filename: _fileName,
        ),
      );

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var jsonResponse = json.decode(responseData);

      if (response.statusCode == 200) {
        if (jsonResponse['success'] == true) {
          setState(() {
            _uploadStatus = '上传成功！小说: ${jsonResponse['novelId']}, 章节数: ${jsonResponse['totalChapters']}';
            _statusColor = Colors.green;
          });
          
          // 延迟一段时间后调用成功回调
          Future.delayed(const Duration(seconds: 2), () {
            if (widget.onUploadSuccess != null) {
              widget.onUploadSuccess!();
            }
          });
        } else {
          setState(() {
            _uploadStatus = '上传失败: ${jsonResponse['message']}';
            _statusColor = Colors.red;
          });
        }
      } else {
        setState(() {
          _uploadStatus = '上传失败: ${response.statusCode} - ${jsonResponse['message'] ?? '未知错误'}';
          _statusColor = Colors.red;
        });
      }
    } catch (e) {
      setState(() {
        _uploadStatus = '上传出错: $e';
        _statusColor = Colors.red;
      });
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _clearSelection() {
    setState(() {
      _fileBytes = null;
      _fileName = '';
      _uploadStatus = '';
      _statusColor = Colors.grey;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('小说上传管理'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '上传小说文件',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              '支持TXT格式文件，系统会自动进行章节分割和存储',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 30),
            
            // 文件选择区域
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey.shade50,
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_upload,
                    size: 60,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '选择TXT小说文件',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    '支持UTF-8、GBK、GB2312等编码格式',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('选择文件'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 文件信息显示
            if (_fileName.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.green.shade300),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.green.shade50,
                ),
                child: Row(
                  children: [
                    Icon(Icons.insert_drive_file, color: Colors.green.shade600),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fileName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '文件大小: ${_getFileSize()} MB',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _clearSelection,
                      icon: Icon(Icons.close, color: Colors.red.shade600),
                      tooltip: '取消选择',
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 30),
            
            // 上传按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isUploading ? null : _uploadFile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isUploading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text('上传中...'),
                        ],
                      )
                    : const Text(
                        '上传小说',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 状态显示
            if (_uploadStatus.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  border: Border.all(color: _statusColor),
                  borderRadius: BorderRadius.circular(8),
                  color: _statusColor.withOpacity(0.1),
                ),
                child: Row(
                  children: [
                    Icon(
                      _statusColor == Colors.green
                          ? Icons.check_circle
                          : _statusColor == Colors.red
                              ? Icons.error
                              : Icons.info,
                      color: _statusColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _uploadStatus,
                        style: TextStyle(color: _statusColor),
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

  String _getFileSize() {
    if (_fileBytes == null) return '0.00';
    final size = _fileBytes!.length;
    final sizeInMB = size / 1024 / 1024;
    return sizeInMB.toStringAsFixed(2);
  }
}