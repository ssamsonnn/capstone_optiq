from django.db import migrations


STANDARDIZED_SECTIONS = [
    ('VERBAL REASONING', 1),
    ('NUMERICAL REASONING', 2),
    ('ABSTRACT REASONING', 3),
    ('PERCEPTUAL SPEED AND ACCURACY PART 2', 4),
    ('MECHANICAL REASONING', 5),
    ('SPACE RELATIONS', 6),
    ('SPELLING', 7),
    ('LANGUAGE USAGE', 8),
]


def seed_standardized_sections(apps, schema_editor):
    AdmissionExam = apps.get_model('exams', 'AdmissionExam')
    AdmissionExamSection = apps.get_model('exams', 'AdmissionExamSection')

    for exam in AdmissionExam.objects.all().iterator():
        # Preserve any existing custom/legacy section setup. Only exams with no
        # sections receive the standardized purchased-paper profile.
        if AdmissionExamSection.objects.filter(exam_id=exam.id).exists():
            continue

        AdmissionExamSection.objects.bulk_create([
            AdmissionExamSection(
                exam_id=exam.id,
                title=title,
                instructions='',
                order=order,
            )
            for title, order in STANDARDIZED_SECTIONS
        ])


def noop_reverse(apps, schema_editor):
    # Deliberately keep the rows on reverse to avoid deleting section data that
    # may already be referenced by qualification criteria/results.
    pass


class Migration(migrations.Migration):
    dependencies = [
        ('exams', '0019_admissionexam_answer_key'),
    ]

    operations = [
        migrations.RunPython(seed_standardized_sections, noop_reverse),
    ]
