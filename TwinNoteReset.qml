import QtQuick 2.0
import MuseScore 3.0

MuseScore {
    version: "4.0"
    description: "Resets noteheads to standard shape and BLACK color. Use after TwinNote Triangle Style."
    menuPath: "Plugins.Notes.Reset TwinNote Style (Full Reset)"

    property string blackColor: "#000000"

    Component.onCompleted: {
        if (mscoreMajorVersion >= 4) {
            title = qsTr("Reset TwinNote Style (Full Reset)")
            categoryCode = "color-notes"
        }
    }

    function resetNoteheadFully(note) {
        // 1. 恢复标准椭圆音符头 (NORMAL)
        note.headGroup = 0;
        // 2. 恢复自动时值填充 (AUTO)
        note.noteheadType = 0;
        // 3. 恢复标准黑色
        note.color = blackColor;
        // 3b. 恢复默认绘制层级 (-1 = 引擎按元素类型自动计算)
        note.z = -1;
        // 4. TwinNoteMapper hides any accidental this note has (and grays it); show it and
        //    restore its color now that we're back to standard noteheads.
        if (note.accidental) {
            note.accidental.visible = true;
            note.accidental.color = blackColor;
        }

        // Also walk the tie chain explicitly (see TwinNoteMapper.qml for why).
        var tied = note.tieForward ? note.tieForward.endNote : null;
        while (tied) {
            if (tied.accidental) {
                tied.accidental.visible = true;
                tied.accidental.color = blackColor;
            }
            tied = tied.tieForward ? tied.tieForward.endNote : null;
        }
        // 5. Restore dot color alongside the notehead.
        for (var i = 0; i < note.dots.length; i++) {
            note.dots[i].color = blackColor;
        }
    }

    function resetChordColor(chord) {
        if (chord.stem) {
            chord.stem.color = blackColor;
        }
        if (chord.hook) {
            chord.hook.color = blackColor;
        }
    }

    function applyToNotesInSelection(func, chordFunc) {
        var cursor = curScore.newCursor();
        cursor.rewind(1);
        var startStaff, endStaff, endTick;
        var fullScore = false;

        if (!cursor.segment) {
            fullScore = true;
            startStaff = 0;
            endStaff = curScore.nstaves - 1;
        } else {
            startStaff = cursor.staffIdx;
            cursor.rewind(2);
            endTick = (cursor.tick === 0) ? curScore.lastSegment.tick + 1 : cursor.tick;
            endStaff = cursor.staffIdx;
        }

        for (var staff = startStaff; staff <= endStaff; staff++) {
            for (var voice = 0; voice < 4; voice++) {
                cursor.rewind(1);
                cursor.voice = voice;
                cursor.staffIdx = staff;
                if (fullScore) cursor.rewind(0);

                while (cursor.segment && (fullScore || cursor.tick < endTick)) {
                    if (cursor.element && (cursor.element.type === 97 || cursor.element.type === Element.CHORD)) {
                        var graceChords = cursor.element.graceNotes;
                        for (var i = 0; i < graceChords.length; i++) {
                            if (chordFunc) chordFunc(graceChords[i]);
                            var gNotes = graceChords[i].notes;
                            for (var j = 0; j < gNotes.length; j++) func(gNotes[j]);
                        }
                        if (chordFunc) chordFunc(cursor.element);
                        var notes = cursor.element.notes;
                        for (var k = 0; k < notes.length; k++) func(notes[k]);
                    }
                    cursor.next();
                }
            }
        }
    }

    onRun: {
        if (typeof curScore === 'undefined')
            (typeof(quit) === 'undefined' ? Qt.quit : quit)();

        curScore.startCmd();
        applyToNotesInSelection(resetNoteheadFully, resetChordColor);
        curScore.endCmd();

        (typeof(quit) === 'undefined' ? Qt.quit : quit)();
    }
}
