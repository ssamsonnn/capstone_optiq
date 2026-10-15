"""Atomic deletion of explicitly selected, instructor-owned bank questions."""
from django.db import transaction
from rest_framework import permissions
from rest_framework.parsers import JSONParser
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import User
from subjects.models import Subject
from .models import AcademicQuestionBankItem


class AcademicQuestionBankBulkDeleteView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [JSONParser]

    def post(self, request, subject_id):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response({'error': 'Only the assigned instructor can delete bank questions.'}, status=403)
        raw_ids = request.data.get('question_bank_ids') if isinstance(request.data, dict) else None
        if (not isinstance(raw_ids, list) or not raw_ids or len(raw_ids) > 10000
                or any(type(value) is not int or value <= 0 for value in raw_ids)):
            return Response({'error': 'Select between 1 and 10,000 valid questions.'}, status=400)
        ids = set(raw_ids)
        with transaction.atomic():
            subject = Subject.objects.select_for_update().filter(
                pk=subject_id, instructor=request.user, is_active=True,
            ).first()
            if subject is None:
                return Response({'error': 'Subject not found or not assigned to you.'}, status=403)
            items = AcademicQuestionBankItem.objects.filter(
                pk__in=ids, subject=subject, created_by=request.user,
            )
            found_ids = set(items.select_for_update().values_list('pk', flat=True))
            if found_ids != ids:
                return Response({
                    'error': 'Some selected questions are no longer available. Refresh the Question Bank and select again. Nothing was deleted.',
                }, status=400)
            # AcademicQuestion.source_bank_item uses SET_NULL: exam copies,
            # their answers, ordering, and results are preserved.
            items.delete()
        return Response({'deleted_count': len(ids)}, status=200)
