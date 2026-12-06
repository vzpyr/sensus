import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/controllers/rich_markdown_editing_controller.dart';

void pressEnter(RichMarkdownEditingController controller) {
  final offset = controller.selection.baseOffset;
  controller.value = TextEditingValue(
    text:
        '${controller.text.substring(0, offset)}\n${controller.text.substring(offset)}',
    selection: TextSelection.collapsed(offset: offset + 1),
  );
}

void main() {
  test('enter continues an empty numbered list', () {
    final controller = RichMarkdownEditingController();
    addTearDown(controller.dispose);
    controller.text = '1. ';
    controller.selection = const TextSelection.collapsed(offset: 3);

    pressEnter(controller);

    expect(controller.text, '1. \n2. ');
    expect(controller.selection.baseOffset, 7);
  });

  test('enter continues an empty bullet list', () {
    final controller = RichMarkdownEditingController();
    addTearDown(controller.dispose);
    controller.text = '- ';
    controller.selection = const TextSelection.collapsed(offset: 2);

    pressEnter(controller);

    expect(controller.text, '- \n- ');
    expect(controller.selection.baseOffset, 5);
  });

  test('enter continues a numbered list with content', () {
    final controller = RichMarkdownEditingController();
    addTearDown(controller.dispose);
    controller.text = '1. one';
    controller.selection = const TextSelection.collapsed(offset: 6);

    pressEnter(controller);

    expect(controller.text, '1. one\n2. ');
    expect(controller.selection.baseOffset, 10);
  });
}
