# User reference direction

Latest refinement: `ui-design-reference-v2.png` supersedes the first preview. It fixes encoding artifacts and adds a clearer type hierarchy, an original authentication emblem, soft card depth, a blue gradient hero and stronger selected-symptom styling. Matching Flutter changes are in `design.dart`, `overview.dart` and `main.dart`. The new image is a code-drawn design reference, not a runtime screenshot; exact layout is still subject to device verification.

The two user-supplied screenshots inform the visual direction: blue/white mobile surfaces, rounded authentication inputs, strong blue primary actions, clear questionnaire steps and separated results/explanations. SympCare retains its own name and original iconography.

Changes applied to the actual Flutter source: blue theme across authentication, dashboard and results; light blue card/chip surfaces; blue hero panel and original orbit illustration; centered authentication branding; confirm-password validation; numbered questionnaire steps; five selectable severity controls matching the API's existing 1–5 scale. The 1–10 scale in a reference was not silently substituted for the current API scale. Social sign-in, remembered sessions and reset-password buttons are not presented as working features when their services are not connected.

`ui-design-reference.png` is a separately drawn design reference to communicate visual direction. It is **not a Flutter runtime screenshot** and does not prove layout/rendering or end-to-end functionality. Actual Flutter analyzer, widget tests and device visual verification remain pending the previously documented runtime download blocker.
