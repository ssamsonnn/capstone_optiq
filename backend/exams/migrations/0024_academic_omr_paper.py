import uuid

from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):
    dependencies = [
        ('exams', '0023_academic_exam_modes_question_bank'),
    ]

    operations = [
        migrations.CreateModel(
            name='AcademicOMRPaper',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('paper_token', models.UUIDField(default=uuid.uuid4, editable=False, unique=True)),
                ('version', models.CharField(default='A', max_length=12)),
                ('is_active', models.BooleanField(default=True)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                ('updated_at', models.DateTimeField(auto_now=True)),
                ('student', models.ForeignKey(limit_choices_to={'role': 'STUDENT'}, on_delete=django.db.models.deletion.CASCADE, related_name='academic_omr_papers', to=settings.AUTH_USER_MODEL)),
                ('test', models.ForeignKey(on_delete=django.db.models.deletion.CASCADE, related_name='omr_papers', to='exams.academictest')),
            ],
            options={
                'ordering': ['student__last_name', 'student__first_name', 'student__username'],
            },
        ),
        migrations.AddConstraint(
            model_name='academicomrpaper',
            constraint=models.UniqueConstraint(fields=('test', 'student'), name='unique_academic_omr_paper_per_student_test'),
        ),
    ]
