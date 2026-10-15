from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('exams', '0022_program_required_standardized_sections'),
        ('subjects', '0005_subject_schedule_days_subject_schedule_end_time_and_more'),
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
    ]

    operations = [
        migrations.AddField(
            model_name='academictest',
            name='exam_mode',
            field=models.CharField(
                choices=[
                    ('REGULAR', 'Regular Exam'),
                    ('BOARD_PRACTICE', 'Board Exam Practice'),
                ],
                default='REGULAR',
                max_length=30,
            ),
        ),
        migrations.CreateModel(
            name='AcademicQuestionBankItem',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('question_text', models.TextField()),
                ('choice_a', models.CharField(max_length=255)),
                ('choice_b', models.CharField(max_length=255)),
                ('choice_c', models.CharField(max_length=255)),
                ('choice_d', models.CharField(max_length=255)),
                ('correct_answer', models.CharField(choices=[('A', 'A'), ('B', 'B'), ('C', 'C'), ('D', 'D')], max_length=1)),
                ('topic', models.CharField(blank=True, default='', max_length=150)),
                ('difficulty', models.CharField(choices=[('EASY', 'Easy'), ('MEDIUM', 'Medium'), ('HARD', 'Hard')], default='MEDIUM', max_length=10)),
                ('usage_type', models.CharField(choices=[('REGULAR', 'Regular Exam'), ('BOARD_PRACTICE', 'Board Exam Practice'), ('BOTH', 'Both')], default='BOTH', max_length=20)),
                ('bloom_level', models.CharField(choices=[('REMEMBER', 'Remember'), ('UNDERSTAND', 'Understand'), ('APPLY', 'Apply'), ('ANALYZE', 'Analyze'), ('EVALUATE', 'Evaluate'), ('CREATE', 'Create')], default='REMEMBER', max_length=20)),
                ('bloom_confidence', models.PositiveSmallIntegerField(default=0)),
                ('source_reference', models.CharField(blank=True, default='', max_length=255)),
                ('rationale', models.TextField(blank=True, default='')),
                ('is_active', models.BooleanField(default=True)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                ('updated_at', models.DateTimeField(auto_now=True)),
                ('created_by', models.ForeignKey(blank=True, limit_choices_to={'role': 'INSTRUCTOR'}, null=True, on_delete=django.db.models.deletion.SET_NULL, related_name='academic_question_bank_items', to=settings.AUTH_USER_MODEL)),
                ('subject', models.ForeignKey(on_delete=django.db.models.deletion.CASCADE, related_name='question_bank_items', to='subjects.subject')),
            ],
            options={
                'ordering': ['-updated_at', '-created_at'],
            },
        ),
        migrations.AddField(
            model_name='academicquestion',
            name='source_bank_item',
            field=models.ForeignKey(blank=True, null=True, on_delete=django.db.models.deletion.SET_NULL, related_name='test_questions', to='exams.academicquestionbankitem'),
        ),
    ]
