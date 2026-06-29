import QtQuick 2.0
import MuseScore 3.0

MuseScore {
    version: "4.0"
    description: "TwinNote Triangle Style: Class A (C,D,E,F#,G#,A#) = Black Up-Triangle; Class B (others) = Gray Down-Triangle."
    menuPath: "Plugins.Notes.Apply TwinNote Style (Triangle)"

    property string grayColor:  "#8b5656"
    property string blackColor: "#006caa"
    property string midGrayColor: "#000000"
    property string transparentColor: "#00000000"

    Component.onCompleted: {
        if (mscoreMajorVersion >= 4) {
            title = qsTr("Apply TwinNote Style (Triangle)")
            categoryCode = "color-notes"
        }
    }

    function applyTriangleStyleLogic(note) {
        var pc = note.pitch % 12;

        // Class A: C, D, E, F#, G#, A# -> pitch % 12 = [0, 2, 4, 6, 8, 10]
        // 正三角（headGroup=5），黑色
        // Class B: C#, D#, F, G, A, B  -> pitch % 12 = [1, 3, 5, 7, 9, 11]
        // 倒三角（headGroup=6），灰色
        var isClassA = ([0, 2, 4, 6, 8, 10].indexOf(pc) !== -1);

        if (isClassA) {
            note.headGroup = 5;      // 正三角
            note.noteheadType = 0;   // AUTO
            note.color = blackColor;
        } else {
            note.headGroup = 6;      // 倒三角
            note.noteheadType = 0;   // AUTO
            note.color = grayColor;
        }

        // Default paint order puts BEAM (z=11500) above NOTE (z=9800), so a steep beam can cover
        // the (now larger/triangular) notehead. Force the notehead to paint on top of everything.
        note.z = 12000;

        // Notehead shape/color already encodes the semitone, so any "#"/"b" is redundant noise
        // here. "visible" gets fought by layout on WholeTone staves (re-asserted on relayout),
        // so hide it via a fully transparent color instead -- that sticks. TwinNoteReset
        // restores the original color afterwards.
        if (note.accidental) {
            note.accidental.visible = false;
            note.accidental.color = transparentColor;
        }

        // Tied-to notes are walked explicitly too: they're regular notes with their own
        // accidental on a WholeTone staff (ties don't suppress it here), but in some chord/voice
        // layouts the segment-cursor walk above can land on them before this function does its
        // job on the chord that originated the tie, so make sure every note in the chain is
        // covered regardless of walk order.
        var tied = note.tieForward ? note.tieForward.endNote : null;
        while (tied) {
            if (tied.accidental) {
                tied.accidental.visible = false;
                tied.accidental.color = transparentColor;
            }
            tied = tied.tieForward ? tied.tieForward.endNote : null;
        }

        // Everything about the note except the notehead color itself becomes medium gray, so the
        // triangle notehead color is the only thing that stands out.
        for (var i = 0; i < note.dots.length; i++) {
            note.dots[i].color = midGrayColor;
        }
    }

    function applyChordGrayLogic(chord) {
        if (chord.stem) {
            chord.stem.color = midGrayColor;
        }
        if (chord.hook) {
            chord.hook.color = midGrayColor;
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
        applyToNotesInSelection(applyTriangleStyleLogic, applyChordGrayLogic);
        curScore.endCmd();

        (typeof(quit) === 'undefined' ? Qt.quit : quit)();
    }
}
