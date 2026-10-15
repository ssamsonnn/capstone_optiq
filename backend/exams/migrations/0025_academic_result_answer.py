from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):
    dependencies = [
        ('exams', '0024_academic_omr_paper'),
    ]

    operations = [
        migrations.CreateModel(
            name='AcademicResultAnswer',
            fields=[
                (
                    'id',
                    models.BigAutoField(
                        auto_created=True,
                        primary_key=True,
                        serialize=False,
                        verbose_name='ID',
                    ),
                ),
                ('question_order', models.PositiveIntegerField()),
                ('selected_answer', models.CharField(blank=True, default='', max_length=1)),
                (
                    'correct_answer',
                    models.CharField(
                        choices=[('A', 'A'), ('B', 'B'), ('C', 'C'), ('D', 'D')],
                        max_length=1,
                    ),
                ),
                ('is_correct', models.BooleanField(default=False)),
                ('detection_status', models.CharField(blank=True, default='OK', max_length=30)),
                ('confidence', models.FloatField(blank=True, null=True)),
                ('bloom_level', models.CharField(blank=True, default='', max_length=20)),
                ('topic', models.CharField(blank=True, default='', max_length=150)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                (
                    'question',
                    models.ForeignKey(
                        blank=True,
                        null=True,
                        on_delete=django.db.models.deletion.SET_NULL,
                        related_name='result_answers',
                        to='exams.academicquestion',
                    ),
                ),
                (
                    'result',
                    models.ForeignKey(
                        on_delete=django.db.models.deletion.CASCADE,
                        related_name='answers',
                        to='exams.academicresult',
                    ),
                ),
            ],
            options={'ordering': ['question_order']},
        ),
        migrations.AddConstraint(
            model_name='academicresultanswer',
            constraint=models.UniqueConstraint(
                fields=('result', 'question_order'),
                name='unique_academic_result_answer_order',
            ),
        ),
    ]
