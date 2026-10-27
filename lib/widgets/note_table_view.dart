import 'package:flutter/material.dart';

import '../models/note_table.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_layout.dart';
import '../theme/sensus_shapes.dart';

class NoteTableView extends StatefulWidget {
  final NoteTable table;
  final ValueChanged<NoteTable> onChanged;
  final VoidCallback onDeleted;
  final bool showDeleteAction;

  const NoteTableView({
    super.key,
    required this.table,
    required this.onChanged,
    required this.onDeleted,
    this.showDeleteAction = true,
  });

  @override
  State<NoteTableView> createState() => _NoteTableViewState();
}

class _NoteTableViewState extends State<NoteTableView> {
  final Map<String, TextEditingController> _controllers = {};
  final List<String> _liveKeys = [];

  String _headerKey(int col) => 'h:$col';

  String _cellKey(int row, int col) => 'c:$row:$col';

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String key, String value) {
    _liveKeys.add(key);
    final existing = _controllers[key];
    if (existing == null) {
      return _controllers[key] = TextEditingController(text: value);
    }
    if (existing.text != value) {
      existing.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    return existing;
  }

  void _releaseOrphans() {
    final live = _liveKeys.toSet();
    _liveKeys.clear();
    _controllers.removeWhere((key, controller) {
      if (live.contains(key)) return false;
      controller.dispose();
      return true;
    });
  }

  void _updateHeader(int colIndex, String value) {
    final headers = List<String>.from(widget.table.headers);
    headers[colIndex] = value;
    widget.onChanged(widget.table.copyWith(headers: headers));
  }

  void _updateCell(int rowIndex, int colIndex, String value) {
    final rows = widget.table.rows.map(List<String>.from).toList();
    rows[rowIndex][colIndex] = value;
    widget.onChanged(widget.table.copyWith(rows: rows));
  }

  Widget _buildCellEditor({
    required String key,
    required String value,
    required TextStyle? style,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: _controller(key, value),
      style: style,
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        hintText: hint,
      ),
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final table = widget.table;
    final borderColor = theme.colorScheme.outlineVariant;
    final hasMultipleRows = table.rows.length > 1;
    final hasMultipleColumns = table.headers.length > 1;

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Card.outlined(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 4.0,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.table_chart_outlined,
                        size: SensusIconSizes.compact,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Table',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.table_rows_outlined),
                        tooltip: 'Add row',
                        onPressed: () => widget.onChanged(table.addRow()),
                      ),
                      IconButton(
                        icon: const Icon(Icons.view_column_outlined),
                        tooltip: 'Add column',
                        onPressed: () => widget.onChanged(table.addColumn()),
                      ),
                      if (widget.showDeleteAction)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          tooltip: 'Delete table',
                          onPressed: widget.onDeleted,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(8.0),
              child: ClipRRect(
                borderRadius: SensusShapes.cardRadius,
                child: Table(
                  defaultColumnWidth: const MaxColumnWidth(
                    FixedColumnWidth(SensusLayout.tableColumnWidth),
                    IntrinsicColumnWidth(),
                  ),
                  columnWidths: {
                    table.headers.length: const IntrinsicColumnWidth(),
                  },
                  border: TableBorder(
                    horizontalInside: BorderSide(color: borderColor),
                    verticalInside: BorderSide(color: borderColor),
                    top: BorderSide(color: borderColor),
                    bottom: BorderSide(color: borderColor),
                    left: BorderSide(color: borderColor),
                    right: BorderSide(color: borderColor),
                    borderRadius: SensusShapes.cardRadius,
                  ),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: table.rows.isEmpty
                            ? SensusShapes.cardRadius
                            : SensusShapes.topOnly,
                      ),
                      children: [
                        for (var col = 0; col < table.headers.length; col++)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _buildCellEditor(
                                    key: _headerKey(col),
                                    value: table.headers[col],
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    hint: 'Header',
                                    onChanged: (value) =>
                                        _updateHeader(col, value),
                                  ),
                                ),
                                if (hasMultipleColumns)
                                  IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    tooltip: 'Delete column',
                                    onPressed: () => widget.onChanged(
                                      table.deleteColumn(col),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox.shrink(),
                      ],
                    ),
                    for (var row = 0; row < table.rows.length; row++)
                      TableRow(
                        children: [
                          for (var col = 0; col < table.rows[row].length; col++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: _buildCellEditor(
                                key: _cellKey(row, col),
                                value: table.rows[row][col],
                                style: theme.textTheme.bodyMedium,
                                hint: 'Cell',
                                onChanged: (value) =>
                                    _updateCell(row, col, value),
                              ),
                            ),
                          hasMultipleRows
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                  ),
                                  tooltip: 'Delete row',
                                  onPressed: () =>
                                      widget.onChanged(table.deleteRow(row)),
                                )
                              : const SizedBox.shrink(),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    _releaseOrphans();
    return content;
  }
}
