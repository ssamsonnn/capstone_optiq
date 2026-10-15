# EvalSmart structural refactor

This version preserves the existing application logic. Large Flutter screen files are separated into a small screen entry file and a `parts/*_state.dart` implementation file using Dart `part`/`part of`, which allows the original private members and methods to stay unchanged.

No Dropbox, booking, occupant, deadline, or paper-generation behavior was intentionally changed in this structural pass.

The local `.env` is excluded for safety. Copy your existing `backend/.env` into this project after extracting. Generated environments/build folders are also excluded.
