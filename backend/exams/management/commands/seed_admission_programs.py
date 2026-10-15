from django.core.management.base import BaseCommand
from django.db import transaction

from accounts.models import Department
from exams.models import AdmissionProgramMaster


DEPARTMENTS = [
    {
        "code": "CAFA",
        "name": "College of Architecture and Fine Arts",
    },
    {
        "code": "CAS",
        "name": "College of Arts and Sciences",
    },
    {
        "code": "CBA",
        "name": "College of Business and Accountancy",
    },
    {
        "code": "CCJC",
        "name": "College of Criminal Justice and Criminology",
    },
    {
        "code": "CCMS",
        "name": "College of Computing and Multimedia Studies",
    },
    {
        "code": "CED",
        "name": "College of Education",
    },
    {
        "code": "CENG",
        "name": "College of Engineering",
    },
    {
        "code": "CIHTM",
        "name": "College of International Hospitality and Tourism Management",
    },
    {
        "code": "CNAHS",
        "name": "College of Nursing and Allied Health Sciences",
    },
    {
        "code": "CME",
        "name": "College of Maritime Education",
    },
]


PROGRAMS = [
    # =========================================================
    # CAFA
    # =========================================================
    {
        "code": "BSARCH",
        "name": "Bachelor of Science in Architecture",
        "department": "CAFA",
    },
    {
        "code": "BFA-VC",
        "name": "Bachelor of Fine Arts with specialization in Visual Communication",
        "department": "CAFA",
    },

    # =========================================================
    # CAS
    # =========================================================
    {
        "code": "BACOMM",
        "name": "Bachelor of Arts in Communication",
        "department": "CAS",
    },
    {
        "code": "BSPSYCH",
        "name": "Bachelor of Science in Psychology",
        "department": "CAS",
    },
    {
        "code": "BAPOLS",
        "name": "Bachelor of Arts in Political Science",
        "department": "CAS",
    },
    {
        "code": "BSPA",
        "name": "Bachelor of Science in Public Administration",
        "department": "CAS",
    },
    {
        "code": "BSES",
        "name": "Bachelor of Science in Environmental Science",
        "department": "CAS",
    },
    {
        "code": "BAEL",
        "name": "Bachelor of Arts in English Language",
        "department": "CAS",
    },
    {
        "code": "BSECON",
        "name": "Bachelor of Science in Economics",
        "department": "CAS",
    },
    {
        "code": "BSBIOL",
        "name": "Bachelor of Science in Biology",
        "department": "CAS",
    },

    # =========================================================
    # CBA
    # =========================================================
    {
        "code": "BSA",
        "name": "Bachelor of Science in Accountancy",
        "department": "CBA",
    },
    {
        "code": "BSMA",
        "name": "Bachelor of Science in Management Accounting",
        "department": "CBA",
    },
    {
        "code": "BSOA",
        "name": "Bachelor of Science in Office Administration",
        "department": "CBA",
    },
    {
        "code": "BSBA-MM",
        "name": "Bachelor of Science in Business Administration major in Marketing Management",
        "department": "CBA",
    },
    {
        "code": "BSBA-HRM",
        "name": "Bachelor of Science in Business Administration major in Human Resource Management",
        "department": "CBA",
    },
    {
        "code": "BSBA-FM",
        "name": "Bachelor of Science in Business Administration major in Financial Management",
        "department": "CBA",
    },
    {
        "code": "BSBA-OM",
        "name": "Bachelor of Science in Business Administration major in Operations Management",
        "department": "CBA",
    },

    # =========================================================
    # CCJC
    # =========================================================
    {
        "code": "BSCRIM",
        "name": "Bachelor of Science in Criminology",
        "department": "CCJC",
    },

    # =========================================================
    # CCMS
    # =========================================================
    {
        "code": "BSCS-DS",
        "name": "Bachelor of Science in Computer Science with specialization in Data Science",
        "department": "CCMS",
    },
    {
        "code": "BSCS-SE",
        "name": "Bachelor of Science in Computer Science with specialization in Software Engineering",
        "department": "CCMS",
    },
    {
        "code": "BSIT-WMA",
        "name": "Bachelor of Science in Information Technology with specialization in Web & Mobile Application",
        "department": "CCMS",
    },
    {
        "code": "BSIT-CN",
        "name": "Bachelor of Science in Information Technology with specialization in CISCO Networking",
        "department": "CCMS",
    },
    {
        "code": "BSEMC-GD",
        "name": "Bachelor of Science in Entertainment & Multimedia Computing with specialization in Game Development",
        "department": "CCMS",
    },
    {
        "code": "BSEMC-DAT",
        "name": "Bachelor of Science in Entertainment & Multimedia Computing with specialization in Digital Animation Technology",
        "department": "CCMS",
    },
    {
        "code": "BMMA",
        "name": "Bachelor of Multimedia Arts with specialization in Visual Design, Video Design, or Game Design",
        "department": "CCMS",
    },

    # =========================================================
    # CED
    # =========================================================
    {
        "code": "BEED",
        "name": "Bachelor of Elementary Education",
        "department": "CED",
    },
    {
        "code": "BSED-ENG",
        "name": "Bachelor of Secondary Education major in English",
        "department": "CED",
    },
    {
        "code": "BSED-FIL",
        "name": "Bachelor of Secondary Education major in Filipino",
        "department": "CED",
    },
    {
        "code": "BSED-MATH",
        "name": "Bachelor of Secondary Education major in Mathematics",
        "department": "CED",
    },
    {
        "code": "BSED-SCI",
        "name": "Bachelor of Secondary Education major in Science",
        "department": "CED",
    },
    {
        "code": "BSED-SS",
        "name": "Bachelor of Secondary Education major in Social Studies",
        "department": "CED",
    },
    {
        "code": "BCAED",
        "name": "Bachelor of Culture and Arts Education",
        "department": "CED",
    },
    {
        "code": "BPED",
        "name": "Bachelor of Physical Education",
        "department": "CED",
    },
    {
        "code": "BLIS",
        "name": "Bachelor of Library and Information Science",
        "department": "CED",
    },

    # =========================================================
    # CENG
    # =========================================================
    {
        "code": "BSCE",
        "name": "Bachelor of Science in Civil Engineering",
        "department": "CENG",
    },
    {
        "code": "BSCPE",
        "name": "Bachelor of Science in Computer Engineering",
        "department": "CENG",
    },
    {
        "code": "BSEE",
        "name": "Bachelor of Science in Electrical Engineering",
        "department": "CENG",
    },
    {
        "code": "BSECE",
        "name": "Bachelor of Science in Electronics Engineering",
        "department": "CENG",
    },
    {
        "code": "BSGE",
        "name": "Bachelor of Science in Geodetic Engineering",
        "department": "CENG",
    },
    {
        "code": "BSIE",
        "name": "Bachelor of Science in Industrial Engineering",
        "department": "CENG",
    },
    {
        "code": "BSME",
        "name": "Bachelor of Science in Mechanical Engineering",
        "department": "CENG",
    },

    # =========================================================
    # CIHTM
    # =========================================================
    {
        "code": "BSTM",
        "name": "Bachelor of Science in Tourism Management",
        "department": "CIHTM",
    },
    {
        "code": "BSHM",
        "name": "Bachelor of Science in Hospitality Management",
        "department": "CIHTM",
    },
    {
        "code": "BSHM-CM",
        "name": "Bachelor of Science in Hospitality Management with specialization in Cruise Management",
        "department": "CIHTM",
    },
    {
        "code": "BSHM-CA",
        "name": "Bachelor of Science in Hospitality Management with specialization in Culinary Arts",
        "department": "CIHTM",
    },

    # =========================================================
    # CNAHS
    # =========================================================
    {
        "code": "BSN",
        "name": "Bachelor of Science in Nursing",
        "department": "CNAHS",
    },
    {
        "code": "BSMEDT",
        "name": "Bachelor of Science in Medical Technology",
        "department": "CNAHS",
    },

    # =========================================================
    # CME
    # =========================================================
    {
        "code": "BSMARE",
        "name": "Bachelor of Science in Marine Engineering",
        "department": "CME",
    },
    {
        "code": "BSMT",
        "name": "Bachelor of Science in Marine Transportation",
        "department": "CME",
    },
]


class Command(BaseCommand):
    help = (
        "Seeds MSEUF Lucena undergraduate admission departments and "
        "AdmissionProgramMaster records."
    )

    @transaction.atomic
    def handle(self, *args, **options):
        department_map = {}

        created_departments = 0
        existing_departments = 0
        created_programs = 0
        updated_programs = 0

        self.stdout.write(
            self.style.MIGRATE_HEADING(
                "Seeding MSEUF Lucena admission program master list..."
            )
        )

        for item in DEPARTMENTS:
            department, created = Department.objects.get_or_create(
                code=item["code"],
                defaults={
                    "name": item["name"],
                },
            )

            department_map[item["code"]] = department

            if created:
                created_departments += 1
                self.stdout.write(
                    self.style.SUCCESS(
                        f"[DEPARTMENT CREATED] "
                        f"{department.code} - {department.name}"
                    )
                )
            else:
                existing_departments += 1
                self.stdout.write(
                    f"[DEPARTMENT EXISTS] "
                    f"{department.code} - {department.name}"
                )

        for item in PROGRAMS:
            department = department_map[item["department"]]

            program, created = AdmissionProgramMaster.objects.update_or_create(
                code=item["code"],
                defaults={
                    "name": item["name"],
                    "department": department,
                    "description": "",
                    "is_active": True,
                },
            )

            if created:
                created_programs += 1
                self.stdout.write(
                    self.style.SUCCESS(
                        f"[PROGRAM CREATED] "
                        f"{program.name} ({program.code})"
                    )
                )
            else:
                updated_programs += 1
                self.stdout.write(
                    f"[PROGRAM UPDATED] "
                    f"{program.name} ({program.code})"
                )

        self.stdout.write("")
        self.stdout.write(
            self.style.SUCCESS(
                "Admission program master seed completed successfully."
            )
        )
        self.stdout.write(
            f"Departments: {created_departments} created, "
            f"{existing_departments} already existed."
        )
        self.stdout.write(
            f"Programs: {created_programs} created, "
            f"{updated_programs} updated."
        )
        self.stdout.write(
            f"Total master programs: "
            f"{AdmissionProgramMaster.objects.count()}"
        )
