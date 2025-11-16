# Startup-Ideas

## 需求概述
该工具演示了“扫描食品配料表并对照参考表输出清真状态”的基本流程，包含：

1. **数据匹配**：使用 `halal_checker/data/halal_reference.csv` 中的参考表，包含配料、清真状态、来源描述和备注。
2. **OCR 支持**：可通过 `--image` 读取配料表照片（需安装 Tesseract + `pytesseract`）。
3. **语言自动识别 + 翻译**：`translation.py` 会尝试检测配料语言并自动翻译到系统语言，默认回退到英文。
4. **输出报告**：`main.py` 会列出每个配料的原文、翻译、清真状态及原料来源。
5. **微信小程序延展**：`docs/WECHAT_MINIPROGRAM.md` 提供了将该逻辑迁移到小程序/云函数的参考步骤。

## 快速开始
1. 安装依赖：
   ```bash
   pip install googletrans==4.0.0rc1 langdetect pillow pytesseract
   ```
   > 若只使用文本输入且不需要翻译，可跳过对应依赖。

2. 运行示例：
   ```bash
   python main.py --text "Gelatin, Vegetable Oil, E471"
   ```

3. 若有配料图片：
   ```bash
   python main.py --image /path/to/label.jpg
   ```

## 输出示例
```
配料: Gelatin
翻译: Gelatin
清真状态: needs verification
原料来源: 通常从猪或牛骨中提取。可选择经过清真认证的牛或鱼明胶。
备注: 若来源未注明，建议联系厂家确认。
----------------------------------------
配料: Vegetable Oil
翻译: Vegetable Oil
清真状态: halal
原料来源: 植物提取的油脂，常见来源包括大豆、菜籽和葵花籽。
备注: 注意配方是否含有动物油混合物。
```

## 如何更新参考表
- 编辑 `halal_checker/data/halal_reference.csv`，保持 CSV 头为 `ingredient,halal_status,source,notes`。
- 小程序或后端可把该 CSV 放到数据库中，以便动态更新。

## 下一步想法
- 将 `translation.py` 中的翻译逻辑替换为离线模型，保障在无网络环境下可用。
- 在微信小程序中增加配料状态颜色标识、用户反馈渠道等功能。
- 把 OCR 部分改造成云端函数，方便移动端调用。
