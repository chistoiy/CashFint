import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class TagManagementScreen extends StatelessWidget {
  const TagManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('标签管理'),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          final tags = provider.tags;

          if (tags.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.label_off, size: 64, color: AppColors.textHint),
                  SizedBox(height: 16),
                  Text('暂无标签', style: AppTextStyles.bodySecondary),
                  SizedBox(height: 8),
                  Text('点击右下角按钮添加标签', style: AppTextStyles.caption),
                ],
              ),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tags.length,
            onReorder: (oldIndex, newIndex) {
              // TODO: Implement reorder
            },
            itemBuilder: (context, index) {
              final tag = tags[index];
              return Card(
                key: ValueKey(tag.id),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.label, color: AppColors.primary),
                  ),
                  title: Text(tag.name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: AppColors.textSecondary),
                        onPressed: () => _showEditTagDialog(context, tag),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.error),
                        onPressed: () => _deleteTag(context, provider, tag),
                      ),
                    ],
                  ),
                  onTap: () => _showEditTagDialog(context, tag),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTagDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddTagDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const _AddTagDialog(),
    );
  }

  void _showEditTagDialog(BuildContext context, Tag tag) {
    showDialog(
      context: context,
      builder: (context) => _AddTagDialog(existingTag: tag),
    );
  }

  void _deleteTag(BuildContext context, TransactionProvider provider, Tag tag) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除标签"${tag.name}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteTag(tag.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('标签已删除')),
              );
            },
            child: const Text('删除', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _AddTagDialog extends StatefulWidget {
  final Tag? existingTag;

  const _AddTagDialog({this.existingTag});

  @override
  State<_AddTagDialog> createState() => _AddTagDialogState();
}

class _AddTagDialogState extends State<_AddTagDialog> {
  final _nameController = TextEditingController();
  bool get isEditing => widget.existingTag != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.existingTag!.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing ? '编辑标签' : '添加标签'),
      content: TextField(
        controller: _nameController,
        maxLength: AppConstants.maxTagNameLength,
        decoration: const InputDecoration(
          labelText: '标签名称',
          hintText: '请输入标签名称',
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(isEditing ? '保存' : '添加'),
        ),
      ],
    );
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入标签名称')),
      );
      return;
    }

    final now = DateTime.now();
    final provider = context.read<TransactionProvider>();

    if (isEditing) {
      final updated = widget.existingTag!.copyWith(
        name: name,
        updatedAt: now,
      );
      provider.updateTag(updated);
    } else {
      final tag = Tag(
        id: const Uuid().v4(),
        name: name,
        createdAt: now,
        updatedAt: now,
      );
      provider.addTag(tag);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isEditing ? '标签已更新' : '标签已添加')),
    );
  }
}
