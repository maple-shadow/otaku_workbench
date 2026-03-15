# 小说服务器 API 文档

## 项目概述

这是一个基于Spring Boot的小说服务器，提供小说管理、章节阅读和文件上传功能。使用MySQL存储元数据，文件系统存储章节内容。

**基础信息**：
- **服务地址**: `http://localhost:8080`
- **API前缀**: `/api`
- **支持跨域**: ✅
- **文件编码**: UTF-8

---

## API端点列表

### 1. 小说管理 API

#### 1.1 获取所有小说列表

**端点**: `GET /api/novels`

**描述**: 获取服务器中所有小说的基本信息列表

**响应示例** (200 OK):
```json
[
  {
    "novelId": "神女大人，请吃掉恶神小姐吧",
    "title": "神女大人，请吃掉恶神小姐吧",
    "description": "小说描述",
    "totalChapters": 25,
    "fileDirectory": "神女大人，请吃掉恶神小姐吧"
  },
  {
    "novelId": "半生出走，归来已是魔法少女妈妈",
    "title": "半生出走，归来已是魔法少女妈妈",
    "description": "小说描述",
    "totalChapters": 30,
    "fileDirectory": "半生出走，归来已是魔法少女妈妈"
  }
]
```

**错误响应**:
- 404 Not Found: 没有找到任何小说

---

#### 1.2 获取指定小说信息

**端点**: `GET /api/novel/{novelId}`

**参数**:
- `novelId` (路径参数): 小说ID（基于文件目录名）

**描述**: 获取指定小说的详细信息

**响应示例** (200 OK):
```json
{
  "novelId": "神女大人，请吃掉恶神小姐吧",
  "title": "神女大人，请吃掉恶神小姐吧",
  "description": "小说描述",
  "totalChapters": 25,
  "fileDirectory": "神女大人，请吃掉恶神小姐吧"
}
```

**错误响应**:
- 404 Not Found: 小说不存在

---

#### 1.3 获取小说章节内容

**端点**: `GET /api/novel/{novelId}/{chapterId}`

**参数**:
- `novelId` (路径参数): 小说ID
- `chapterId` (路径参数): 章节编号（纯数字，不带扩展名）

**描述**: 获取指定小说的指定章节内容，包含章节导航信息

**响应示例** (200 OK):
```json
{
  "novelId": "神女大人，请吃掉恶神小姐吧",
  "chapterId": "1",
  "title": "前言",
  "content": "这是小说的前言内容...",
  "chapterNumber": 1,
  "nextChapterId": "2",
  "prevChapterId": null,
  "totalChapters": 25
}
```

**字段说明**:
- `nextChapterId`: 下一章节编号（null表示最后一章）
- `prevChapterId`: 上一章节编号（null表示第一章）
- `chapterNumber`: 章节序号
- `totalChapters`: 小说总章节数

**错误响应**:
- 404 Not Found: 小说或章节不存在

---

#### 1.4 删除小说

**端点**: `DELETE /api/novel/{novelId}`

**参数**:
- `novelId` (路径参数): 小说ID（基于文件目录名）

**描述**: 删除指定小说，包括数据库中的元数据和文件系统中的章节文件

**成功响应** (200 OK):
```json
{
  "success": true,
  "message": "小说删除成功",
  "novelId": "神女大人，请吃掉恶神小姐吧"
}
```

**失败响应** (400 Bad Request):
```json
{
  "success": false,
  "message": "小说删除失败: 小说不存在或删除过程中出错",
  "novelId": "神女大人，请吃掉恶神小姐吧"
}
```

**错误响应**:
- 400 Bad Request: 小说不存在或删除过程中出错
- 500 Internal Server Error: 服务器内部错误

**删除操作包括**:
1. 删除文件系统中的小说目录和所有章节文件
2. 删除数据库中的小说元数据
3. 删除数据库中的所有章节元数据

---

### 2. 文件上传 API

#### 2.1 上传小说文件

**端点**: `POST /api/upload/novel`

**Content-Type**: `multipart/form-data`

**参数**:
- `file` (文件): TXT格式的小说文件

**描述**: 上传TXT小说文件，系统会自动进行章节分割、文件存储和数据库更新

**请求示例**:
```bash
curl -X POST http://localhost:8080/api/upload/novel \
  -F "file=@/path/to/novel.txt"
```

**成功响应** (200 OK):
```json
{
  "success": true,
  "message": "上传成功",
  "novelId": "三体",
  "totalChapters": 25,
  "filePath": "D:\\Projects\\MyProjects\\otaku_server\\books\\三体"
}
```

**失败响应** (400 Bad Request):
```json
{
  "success": false,
  "message": "小说已存在: 三体",
  "novelId": null,
  "totalChapters": 0,
  "filePath": null
}
```

**错误情况**:
- 400: 文件为空、文件格式错误、小说已存在、未检测到章节
- 500: 服务器内部错误

**支持的文件编码**:
- UTF-8（带/不带BOM）
- GBK/GB2312
- ISO-8859-1
- US-ASCII

---

## 数据模型

### NovelInfo（小说信息）
```typescript
interface NovelInfo {
  novelId: string;          // 小说ID（基于文件目录名）
  title: string;           // 小说标题
  description: string;     // 小说描述
  totalChapters: number;   // 总章节数
  fileDirectory: string;   // 文件目录路径
}
```

### ChapterInfo（章节信息）
```typescript
interface ChapterInfo {
  novelId: string;         // 小说ID
  chapterId: string;       // 章节ID（纯数字）
  title: string;          // 章节标题
  content: string;        // 章节内容
  chapterNumber: number;  // 章节序号
  nextChapterId: string | null;  // 下一章节ID
  prevChapterId: string | null;  // 上一章节ID
  totalChapters: number;  // 小说总章节数
}
```

### UploadResponse（上传响应）
```typescript
interface UploadResponse {
  success: boolean;       // 是否成功
  message: string;        // 消息
  novelId: string | null; // 小说ID
  totalChapters: number;  // 总章节数
  filePath: string | null; // 文件路径
}
```

### DeleteResponse（删除响应）
```typescript
interface DeleteResponse {
  success: boolean;       // 是否成功
  message: string;        // 消息
  novelId: string;        // 小说ID
}
```

---

## 文件存储结构

```
books/
├── 小说名称1/
│   ├── 1-前言.txt
│   ├── 2-第一章.txt
│   ├── 3-第二章.txt
│   └── ...
├── 小说名称2/
│   ├── 1-前言.txt
│   ├── 2-第一章.txt
│   └── ...
└── ...
```

**文件命名规则**: `{章节编号}-{章节标题}.txt`

---

## 数据库表结构

### novels 表（小说元数据）
| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGINT | 主键 |
| title | VARCHAR | 小说标题 |
| description | VARCHAR | 小说描述 |
| file_directory | VARCHAR | 文件目录名 |
| total_chapters | INT | 总章节数 |
| created_at | TIMESTAMP | 创建时间 |
| updated_at | TIMESTAMP | 更新时间 |

### chapters 表（章节元数据）
| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGINT | 主键 |
| novel_id | BIGINT | 小说ID（外键） |
| title | VARCHAR | 章节标题 |
| chapter_number | INT | 章节编号 |
| file_name | VARCHAR | 文件名 |
| prev_chapter_id | BIGINT | 上一章节ID |
| next_chapter_id | BIGINT | 下一章节ID |
| word_count | INT | 章节字数 |

---

## 章节识别规则

系统使用正则表达式识别章节标题：

**支持的章节标题格式**:
- `第X章`、`第X回`、`第X节`
- 支持中文数字和阿拉伯数字
- 支持空格和特殊符号
- `序章`

**示例**:
- `第一章 开始`
- `第1章 开始`
- `第 一 章 开始`
- `序章`

---

## 使用示例

### 前端集成示例

```javascript
// 1. 获取小说列表
async function getNovels() {
  const response = await fetch('/api/novels');
  const novels = await response.json();
  return novels;
}

// 2. 获取章节内容
async function getChapter(novelId, chapterId) {
  const response = await fetch(`/api/novel/${novelId}/${chapterId}`);
  if (response.status === 404) {
    throw new Error('章节不存在');
  }
  const chapter = await response.json();
  return chapter;
}

// 3. 上传小说文件
async function uploadNovel(file) {
  const formData = new FormData();
  formData.append('file', file);
  
  const response = await fetch('/api/upload/novel', {
    method: 'POST',
    body: formData
  });
  
  const result = await response.json();
  if (!result.success) {
    throw new Error(result.message);
  }
  return result;
}
```

### 章节导航示例

```javascript
// 阅读器章节导航功能
async function navigateChapter(novelId, currentChapterId, direction) {
  const currentChapter = await getChapter(novelId, currentChapterId);
  
  let nextChapterId;
  if (direction === 'next' && currentChapter.nextChapterId) {
    nextChapterId = currentChapter.nextChapterId;
  } else if (direction === 'prev' && currentChapter.prevChapterId) {
    nextChapterId = currentChapter.prevChapterId;
  } else {
    // 已经是第一/最后一章
    return null;
  }
  
  return await getChapter(novelId, nextChapterId);
}
```

---

## 错误处理

### HTTP状态码
- **200**: 请求成功
- **400**: 客户端错误（参数错误、业务逻辑错误）
- **404**: 资源不存在
- **500**: 服务器内部错误

### 错误消息格式
所有错误响应都包含详细的错误消息，便于前端显示给用户。

---

## 部署配置

### 环境变量配置
```properties
# 数据库配置
spring.datasource.url=jdbc:mysql://localhost:3306/otaku_server
spring.datasource.username=root
spring.datasource.password=your_password

# 小说文件目录
novel.books-directory=books

# 服务器端口
server.port=8080
```

### 启动命令
```bash
# 开发环境
./mvnw spring-boot:run

# 生产环境
java -jar otaku_server.jar
```

---

## 版本信息

- **当前版本**: v1.0.0
- **Spring Boot**: 3.x
- **Java**: 17+
- **数据库**: MySQL 8.0+

---

## 技术支持

如有问题或建议，请联系项目维护者。