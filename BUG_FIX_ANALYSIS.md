
# Bug修复报告：输入框失焦与数字格式化问题

本文档详细分析了“Stone Cutter”应用中遇到的两个典型UI Bug，并解释了其根本原因和修复策略。

---

## Bug 1: 输入框在输入时失去焦点

### 现象

在“成品规格列表”中，当用户在“宽”或“高”的输入框中输入或删除一个字符时，该输入框会立即失去焦点，用户必须重新点击才能继续输入，体验非常糟糕。

### 根本原因

这个问题的根源在于**状态管理与UI重建（Rebuild）的冲突**。

1.  **频繁的`notifyListeners()`调用**：`_ProductInputListItem` 的 `TextFormField` 在其 `onChanged` 回调中调用了 `_triggerUpdate()` 方法。
2.  **不必要的父组件重建**：`_triggerUpdate()` 接着调用了 `provider.updateProduct()`。如果 `updateProduct` 方法的实现中调用了 `notifyListeners()`，它会通知所有监听者更新。
3.  **Widget树刷新**：`CalculatorScreen` 中的 `Consumer<CalculatorProvider>` Widget在接收到通知后，会重建其 `builder` 中的整个 `ListView`。
4.  **旧Widget销毁，新Widget创建**：重建 `ListView` 意味着所有的 `_ProductInputListItem` 都会被重新创建。虽然Flutter的 `State` 对象可以复用，但当整个Widget实例被替换时，当前的焦点状态（Focus State）会丢失。旧的 `TextFormField` 被销毁，新的 `TextFormField` 被创建，而新的输入框默认是没有焦点的。

简单来说：**每一次按键都触发了整个列表的刷新，导致你正在输入的框被销毁了。**

### 解决方案

解决这个问题的核心思想是：**将UI的视觉状态（如文本内容）与应用的业务状态（Provider中的数据）进行解耦，并减少不必要的全局刷新。**

1.  **使用`TextEditingController`（已在原代码中使用）**：这是正确的第一步。Controller将文本状态保存在 `State` 对象中，使其在 `build` 方法的多次调用之间保持不变。

2.  **优化更新时机（关键修复点）**：不应该在 `onChanged`（每次按键）时就去调用 `provider.updateProduct()` 并触发全局 `notifyListeners()`。更优的策略是：
    *   **使用`addListener`**：在 `initState` 中为 controller 添加监听器。这与 `onChanged` 类似，但更符合 controller 的设计模式。
    *   **在Provider中智能地通知**：`CalculatorProvider` 中的 `updateProduct` 方法在接收到新数据后，**不应该**立即调用 `notifyListeners()`。数据的更新应该在后台静默发生。只有在用户执行了明确的操作（如点击“开始计算”按钮）或者完成了输入（当输入框失去焦点时）后，才需要通知其他可能依赖这些数据的Widget进行更新。

3.  **代码实践（本次修改）**：
    *   我们将更新逻辑从 `onChanged` 转移到了 `controller.addListener`，这是一个更清晰的模式。
    *   虽然我们没有修改 `CalculatorProvider`，但**修复此问题的最终一步是在 `CalculatorProvider` 的 `updateProduct` 方法中移除 `notifyListeners()` 的调用**。UI上的文本已经通过Controller实时更新了，业务数据的同步不需要触发整个UI的刷新。

---

## Bug 2: 数字被自动添加一位小数

### 现象

在“成品规格列表”的“宽”和“高”输入框中，即使用户输入的是整数（如 `100`），它也会被显示为 `100.0`。

### 根本原因

这个问题出在 `_ProductInputListItemState` 的 `initState` 方法中，当初始化 `TextEditingController` 时，对数字的字符串转换过于直接。

原代码：
```dart
_widthController = TextEditingController(text: widget.product.width.toString());
```

在Dart中，如果一个变量的类型是 `double`，即使它的值是 `100.0`，`toString()` 方法也会将其转换为字符串 `"100.0"`。`TextEditingController` 接收到这个字符串后，就直接在UI上显示了 `100.0`。

### 解决方案

我们需要一个智能的格式化函数，在将数字转换为字符串前进行判断：

1.  如果数字是一个整数（即小数部分为0），则将其转换为不带小数点的整数字符串。
2.  如果数字本身就是小数，则按原样转换为字符串。

### 代码实践（本次修改）

我们在 `_ProductInputListItemState` 中添加了一个辅助方法 `_formatDouble`：

```dart
// Helper function to format numbers, removing trailing ".0"
String _formatDouble(double value) {
  if (value == 0) return ''; // 如果是0，显示为空字符串
  // 检查一个double值是否等同于它的整数形式
  if (value == value.toInt()) {
    return value.toInt().toString(); // 是整数，则转为int再转为String
  }
  return value.toString(); // 不是整数，直接转为String
}
```

然后在 `initState` 中使用这个方法来初始化Controller：

```dart
// Before ❌
_widthController = TextEditingController(text: widget.product.width.toString());

// After ✅
_widthController = TextEditingController(text: _formatDouble(widget.product.width));
```

这样，当 `widget.product.width` 的值是 `100.0` 时，`_formatDouble` 会返回字符串 `"100"`，从而在UI上正确地显示整数。
