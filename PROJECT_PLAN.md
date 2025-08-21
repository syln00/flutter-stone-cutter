# 石材切割计算器 - 项目规划与算法设计

本文档详细描述了“石材切割计算器”Flutter应用的设计规划、核心算法、项目结构和技术选型。

## 1. 核心目标

开发一个实用工具，帮助用户计算如何在一块大的石板上最高效地切割出所需尺寸的多个成品。应用需提供可视化结果，并能保存历史输入以便快速使用。

## 2. 技术选型

- **框架**: Flutter
- **状态管理**: `provider` - 轻量、高效，适合此规模的应用。
- **持久化**: `shared_preferences` - 用于保存用户输入的历史规格。
- **UI**: Material Design

## 3. 项目结构

```
stone_cutter/
|-- lib/
|   |-- main.dart           # App入口
|   |-- models/             # 数据模型
|   |   |-- slab.dart         # 石板尺寸
|   |   |-- product.dart      # 产品尺寸和数量
|   |   `-- cut_result.dart   # 切割计算结果
|   |-- providers/          # 状态管理
|   |   `-- calculator_provider.dart # 应用核心逻辑和状态
|   |-- screens/            # 主屏幕
|   |   `-- calculator_screen.dart # 应用主界面
|   |-- widgets/            # 可复用的UI组件
|   |   |-- cut_visualizer.dart # 切割图绘制器 (使用CustomPaint)
|   |   |-- product_input_list.dart # 产品输入列表
|   |   `-- history_view.dart     # 历史记录视图
|   `-- services/           # 服务层
|       `-- history_service.dart  # 用于保存和读取历史记录
|-- pubspec.yaml
`-- PROJECT_PLAN.md
```

## 4. 数据模型 (`models/`)

- **`Slab`**:
  - `double width`: 原始石板宽度
  - `double height`: 原始石板高度

- **`Product`**:
  - `double width`: 成品宽度
  - `double height`: 成品高度
  - `int quantity`: 数量

- **`CutResult`**:
  - `bool isSuccess`: 计算是否成功
  - `List<PlacedProduct> placedProducts`: 已成功放置的产品列表，包含位置信息。
  - `List<Slab> remainingSlabs`: 剩余的规整板材列表。
  - `List<Product> failedProducts`: 在失败情况下，无法放置的产品列表。

## 5. 状态管理 (`providers/`)

**`CalculatorProvider`** (`ChangeNotifier`)
- **状态 (State)**:
  - `Slab mainSlab`: 当前原始石板。
  - `List<Product> products`: 需要切割的产品列表。
  - `CutResult? result`: 上一次的计算结果。
  - `List<Product> history`: 历史规格列表。
- **核心方法 (Methods)**:
  - `void addProduct(Product p)`: 添加一个产品，如果规格已存在则合并数量。
  - `void removeProduct(Product p)`: 移除一个产品。
  - `void updateProduct(...)`: 更新一个产品。
  - `Future<void> loadHistory()`: 从持久化层加载历史。
  - `Future<void> saveHistory()`: 将当前规格存入历史。
  - `void calculate()`: 执行核心切割算法，更新`result`，并通知监听器。

## 6. 核心算法设计

切割石板本质上是一个二维装箱问题（2D Bin Packing Problem），这是一个已知的NP-hard问题。为了在移动应用上获得快速响应，我们将采用一个高效的 **启发式贪心算法**，而不是寻求理论上的绝对最优解。

### 算法名称: **货架算法 (Shelf Algorithm) 的变种**

### 步骤:

1.  **预检 (Pre-check)**:
    -   计算所有需要切割的 `Product` 的总面积 (`total_product_area`)。
    -   如果 `total_product_area` > `mainSlab.area`，则直接判定为失败。
    -   检查是否有任何一个 `Product` 的单边尺寸大于 `mainSlab` 的对应尺寸，如果有，也直接失败。

2.  **排序 (Sort)**:
    -   将 `List<Product>` 展开为单个产品列表（一个数量为3的产品会变成3个独立产品）。
    -   对列表进行降序排序。排序策略是关键，优先选择 **按高度（height）降序**，其次 **按宽度（width）降序**。这有助于优先放置大块、高的材料，使得剩余空间更为规整。

3.  **放置 (Placement)**:
    -   维护一个数据结构来记录剩余的可用空间。最简单的方式是将其视为多个矩形空间（初始时只有一个，即整个石板）。
    -   遍历排序后的产品列表，为每个产品寻找合适的安放位置。
    -   **寻找位置**: 遍历所有可用的矩形空间，寻找第一个能容纳当前产品的空间（左下角对齐）。
    -   **分割空间**: 当一个产品被放置在一个可用空间矩形 `R` 的左下角时，`R` 会被分割成两个新的更小的可用空间矩形：
        -   一个在产品上方。
        -   一个在产品右方。
    -   从可用空间列表中移除旧的 `R`，并添加这两个新的小矩形。
    -   记录下成功放置的产品及其在石板上的绝对坐标。

4.  **处理失败**:
    -   如果在遍历所有可用空间后，仍然无法为某个产品找到位置，则该产品被视为无法放置。
    -   算法终止，`CutResult` 标记为失败，并记录下是哪个产品导致了失败。

5.  **生成结果**:
    -   **成功**: `CutResult` 包含所有产品的位置信息和最终剩余的矩形空间列表。
    -   **失败**: `CutResult` 包含已成功放置的产品和导致失败的产品列表。这使得UI可以绘制出部分成功的布局和失败的提示。

### 可视化逻辑 (`cut_visualizer.dart`):

-   **成功**: 绘制石板边界，然后遍历 `CutResult.placedProducts` 绘制每一个实线矩形并标注尺寸。最后绘制 `CutResult.remainingSlabs`。
-   **失败**: 绘制石板边界和已放置的产品。然后，找到第一个失败的产品，在它尝试放置但失败的位置，用 **红色虚线** 绘制其轮廓，以向用户说明失败原因。
