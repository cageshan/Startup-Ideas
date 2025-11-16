# 将配料清真扫描方案迁移到微信小程序的建议

下面的步骤提供了一个可行的参考架构：

1. **前端小程序**
   - 使用 `camera` 或 `image` 组件让用户拍照/上传配料表。
   - 通过 `wx.getSystemInfo` 获取用户终端语言，并在请求中带上，例如 `accept-language` 头或自定义字段。
   - 发送文本或图片到后端云函数。

2. **云函数/后端**
   - 在腾讯云云开发或自建服务上部署 `main.py` 中的逻辑。
   - 对图片做 OCR 可使用 `pytesseract` 或直接调用腾讯云 OCR API，并把识别到的文本传给 `IngredientChecker`。
   - 使用云数据库存储/更新 `halal_reference.csv` 的内容，便于远程维护。
   - 返回结构化 JSON，例如：
     ```json
     {
       "items": [
         {
           "original": "gelatin",
           "translated": "明胶",
           "status": "needs verification",
           "source": "通常从猪或牛骨中提取……",
           "notes": "若来源未注明……"
         }
       ]
     }
     ```

3. **本地化与扩展**
   - 如果需要离线翻译，可把 `translation.py` 替换成调用本地化模型（如 `argos-translate`）。
   - 通过云函数的定时任务同步附件表格（CSV/Sheet）到服务端，保证数据更新。

4. **UI 呈现**
   - 小程序端根据返回值显示配料原文、翻译、清真状态和原料来源。
   - 根据状态（`halal` / `needs verification` / `haram` / `not in reference`）使用不同颜色标签，帮助用户快速判断。

该文档与 `main.py` 的 CLI 逻辑保持一致，方便先在本地验证，再迁移到微信环境。
