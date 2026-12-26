"""Run the actual helper; decode synthetic output independently of GES."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import queue
import threading
import unittest

WORKER = Path(sys.argv.pop(1)).resolve()
FIXTURE = Path(__file__).resolve().parents[2] / "test/fixtures/synthetic-colors.mp4"


class WorkerTests(unittest.TestCase):
    def invoke(self, method="renderVideo", args=None, raw=None, on_data=None):
        self.directory = tempfile.TemporaryDirectory(prefix="native media test ")
        self.addCleanup(self.directory.cleanup)
        request = dict(protocol=1, method=method, arguments=args or {},
                       workingDirectory=self.directory.name)
        # communicate closes stdin. Native clients keep it open until result;
        # this test supplies a pipe and acknowledges the result below instead.
        child = subprocess.Popen([str(WORKER)], stdin=subprocess.PIPE,
                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                 text=True)
        self.addCleanup(self.stop, child)
        child.stdin.write((raw if raw is not None else json.dumps(request)) + "\n")
        child.stdin.flush()
        events = []
        lines = queue.Queue()
        def read_lines():
            for line in child.stdout:
                lines.put(line)
            lines.put(None)
        reader = threading.Thread(target=read_lines, daemon=True)
        reader.start()
        while True:
            line = lines.get(timeout=30)
            if line is None:
                break
            event = json.loads(line)
            events.append(event)
            self.assertEqual(event["protocol"], 1)
            if event['event'] == 'data':
                self.assertEqual(event['sequence'], 1 + sum(e['event'] == 'data' for e in events[:-1]))
                if on_data:
                    on_data(event['value'])
                child.stdin.write(json.dumps(dict(protocol=1, ack=event['sequence'])) + '\n')
                child.stdin.flush()
            if event["event"] in ("result", "error"):
                child.stdin.close()
                break
        child.wait(timeout=30)
        reader.join(timeout=1)
        self.assertFalse(reader.is_alive())
        child.stdout.close()
        return child.returncode, events

    @staticmethod
    def stop(child):
        if child.poll() is None:
            child.kill()
            child.wait()
        if child.stdin and not child.stdin.closed:
            child.stdin.close()
        if child.stdout:
            child.stdout.close()

    def test_bad_json_is_classified_without_echoing_payload(self):
        code, events = self.invoke(raw="synthetic-private-payload")
        self.assertNotEqual(code, 0)
        self.assertEqual(events, [dict(protocol=1, event="error", value="request")])

    def test_missing_input_has_no_output(self):
        code, events = self.invoke(args={"videoClips": [{"inputPath": "/missing"}]})
        self.assertNotEqual(code, 0)
        self.assertEqual(events[-1]["value"], "input")
        self.assertEqual(list(Path(self.directory.name).iterdir()), [])

    def test_unknown_effect_is_rejected_instead_of_silently_omitted(self):
        code, events = self.invoke(args={
            "videoClips": [{"inputPath": str(FIXTURE)}],
            "customEffects": [{"effectId": "unimplemented"}],
        })
        self.assertNotEqual(code, 0)
        self.assertEqual(events[-1]["value"], "unsupported")
        self.assertEqual(list(Path(self.directory.name).iterdir()), [])

    def test_sdk_render_options_are_accepted_only_while_off(self):
        # The SDK sends these with every render, set or not.
        off = dict(constantFrameRate=None, maxLoudness=None, toneMapHdrToSdr=False)
        clips = [{"inputPath": str(FIXTURE)}]
        for name, value in dict(constantFrameRate=30, maxLoudness=-14.0,
                                toneMapHdrToSdr=True).items():
            with self.subTest(option=name):
                code, events = self.invoke(args={"videoClips": clips, **off, name: value})
                self.assertNotEqual(code, 0)
                self.assertEqual(events[-1]["value"], "unsupported")
                self.assertEqual(list(Path(self.directory.name).iterdir()), [])
        code, events = self.invoke(args={"videoClips": clips, **off})
        self.assertEqual(code, 0, events)

    def test_metadata_matches_encoded_media(self):
        code, events = self.invoke('getMetadata', {
            'inputPath': str(FIXTURE), 'extension': 'mp4',
            'checkStreamingOptimization': True,
        })
        self.assertEqual(code, 0, events)
        metadata = events[-1]['value']
        self.assertEqual((metadata['width'], metadata['height']), (128, 240))
        self.assertAlmostEqual(metadata['duration'], 1000, delta=50)
        self.assertEqual(metadata['rotation'], 0)
        self.assertEqual(metadata['fileSize'], FIXTURE.stat().st_size)
        self.assertEqual(metadata['frameRate'], 20.0)
        self.assertFalse(metadata['isOptimizedForStreaming'])
        self.assertNotIn('latitude', metadata)
        self.assertNotIn('longitude', metadata)

    def test_metadata_supports_audio_only_imports_without_inventing_video_dimensions(self):
        directory = tempfile.TemporaryDirectory(prefix='audio only input ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'audio.wav'
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(FIXTURE), '-vn',
            '-c:a', 'pcm_s16le', str(source)], check=True)
        code, events = self.invoke('getMetadata', {'inputPath': str(source)})
        self.assertEqual(code, 0, events)
        metadata = events[-1]['value']
        self.assertEqual((metadata['width'], metadata['height']), (0, 0))
        self.assertFalse(metadata['hasVideo'])
        self.assertTrue(metadata['hasAudio'])
        self.assertAlmostEqual(metadata['duration'], 1000, delta=50)
        self.assertNotIn('frameRate', metadata)

    def test_metadata_omits_zero_frame_rate_for_vfr_clips(self):
        directory = tempfile.TemporaryDirectory(prefix='vfr input ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'vfr.mkv'
        # Variable frame intervals in Matroska omit DefaultDuration so
        # GStreamer's discoverer reports framerate 0/1.
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi',
            '-i', 'color=red:s=128x240:r=20:d=1',
            '-vf', "setpts='if(eq(N,0),0,N*N*0.002/TB)'",
            '-fps_mode', 'vfr', '-c:v', 'libx264', '-an', str(source)], check=True)
        code, events = self.invoke('getMetadata', {'inputPath': str(source)})
        self.assertEqual(code, 0, events)
        metadata = events[-1]['value']
        self.assertTrue(metadata['hasVideo'])
        self.assertEqual((metadata['width'], metadata['height']), (128, 240))
        if 'frameRate' in metadata:
            self.assertGreater(metadata['frameRate'], 0)

    def test_hd_export_uses_scaled_video_bitrate(self):
        directory = tempfile.TemporaryDirectory(prefix='hd bitrate input ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'hd-complex.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi',
            '-i', 'testsrc2=s=1280x720:r=30:d=1',
            '-vf', 'noise=alls=30:allf=t',
            '-c:v', 'libx264', '-b:v', '4000k', '-an', str(source)], check=True)
        code, events = self.invoke(args={
            'videoClips': [{'inputPath': str(source)}],
            'enableAudio': False,
        })
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-show_streams', '-of', 'json', str(output)]))['streams']
        video = next(s for s in streams if s['codec_type'] == 'video')
        self.assertEqual((video['width'], video['height']), (1280, 720))
        # Must exceed openh264enc's 128 kbit/s default by a wide margin.
        self.assertGreater(int(video['bit_rate']), 500_000)

    def test_detects_actual_audio_track(self):
        code, events = self.invoke('hasAudioTrack', {'inputPath': str(FIXTURE)})
        self.assertEqual(code, 0, events)
        self.assertIs(events[-1]['value'], True)

    def test_concatenated_trimmed_segments_preserve_order_and_audio(self):
        directory = tempfile.TemporaryDirectory(prefix='ordered input clips ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'moving with audio.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(self.moving_fixture()),
            '-i', str(FIXTURE), '-map', '0:v', '-map', '1:a', '-c', 'copy',
            '-shortest', str(source)], check=True)
        other = Path(directory.name) / 'other moving with audio.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(source),
            '-vf', 'negate', '-c:v', 'libx264', '-c:a', 'copy', str(other)], check=True)
        code, events = self.invoke(args={'videoClips': [
            {'inputPath': str(source), 'startUs': 500000, 'endUs': 1000000},
            {'inputPath': str(other), 'startUs': 0, 'endUs': 500000},
        ]})
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-count_frames', '-show_streams', '-show_format', '-of', 'json', str(output)]))
        video = next(s for s in probe['streams'] if s['codec_type'] == 'video')
        audio = next(s for s in probe['streams'] if s['codec_type'] == 'audio')
        self.assertEqual((video['width'], video['height'], video['nb_read_frames']), (128, 240, '10'))
        self.assertEqual(audio['codec_name'], 'aac')
        self.assertAlmostEqual(float(probe['format']['duration']), 1.0, delta=0.06)
        pictures = [subprocess.check_output(['ffmpeg', '-v', 'error', '-ss', time,
            '-i', str(output), '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])
            for time in ['0.25', '0.75']]
        self.assertGreater(pictures[0][2], 220)
        self.assertLess(pictures[0][0], 30)
        self.assertLess(pictures[1][0], 30)
        self.assertGreater(pictures[1][1], 220)
        self.assertGreater(pictures[1][2], 220)
        samples = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(output),
            '-vn', '-f', 's16le', '-ac', '1', '-ar', '16000', '-'])
        import array
        pcm = array.array('h', samples)
        for start in [1600, 7200, 12800]:
            window = pcm[start:start + 1600]
            self.assertEqual(len(window), 1600)
            self.assertGreater((sum(float(x) ** 2 for x in window) / len(window)) ** 0.5, 100)

    def test_invalid_later_clip_does_not_leave_partial_render_output(self):
        code, events = self.invoke(args={'videoClips': [
            {'inputPath': str(FIXTURE)}, {'inputPath': '/missing/second.mp4'},
        ]})
        self.assertNotEqual(code, 0)
        self.assertEqual(events[-1]['value'], 'input')
        self.assertEqual(list(Path(self.directory.name).iterdir()), [])

    def test_silent_then_audible_join_preserves_timing_and_common_cadence(self):
        code, events = self.invoke(args={'videoClips': [
            {'inputPath': str(self.moving_fixture()), 'startUs': 500000, 'endUs': 1000000},
            {'inputPath': str(FIXTURE), 'endUs': 500000},
        ]})
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-count_frames', '-show_streams', '-show_format', '-of', 'json', str(output)]))
        video = next(s for s in probe['streams'] if s['codec_type'] == 'video')
        self.assertEqual(video['nb_read_frames'], '20')
        self.assertEqual(video['r_frame_rate'], '20/1')
        self.assertAlmostEqual(float(probe['format']['duration']), 1.0, delta=0.06)
        samples = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(output),
            '-vn', '-f', 's16le', '-ac', '1', '-ar', '16000', '-'])
        import array
        pcm = array.array('h', samples)
        silence = pcm[1600:3200]
        audible = pcm[11200:12800]
        self.assertEqual(len(silence), 1600)
        self.assertEqual(len(audible), 1600)
        self.assertLessEqual(max(abs(x) for x in silence), 1)
        self.assertGreater((sum(float(x) ** 2 for x in audible) / len(audible)) ** 0.5, 100)

    def test_muted_join_has_only_video_with_all_segment_frames(self):
        code, events = self.invoke(args={'videoClips': [
            {'inputPath': str(FIXTURE), 'endUs': 500000},
            {'inputPath': str(FIXTURE), 'startUs': 500000, 'endUs': 1000000},
        ], 'enableAudio': False})
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-count_frames', '-show_streams', '-of', 'json', str(output)]))['streams']
        self.assertEqual([s['codec_type'] for s in streams], ['video'])
        self.assertEqual(streams[0]['nb_read_frames'], '20')
        self.assertEqual((streams[0]['width'], streams[0]['height']), (128, 240))
        self.assertGreater(self.rgb(output)[(120 * 128 + 16) * 3], 220)

    def test_disabled_audio_omits_audio_track_and_preserves_video(self):
        code, events = self.invoke(args={
            'videoClips': [{'inputPath': str(FIXTURE)}], 'enableAudio': False,
        })
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-count_frames', '-show_streams', '-of', 'json', str(output)]))['streams']
        self.assertEqual([stream['codec_type'] for stream in streams], ['video'])
        self.assertEqual((streams[0]['width'], streams[0]['height']), (128, 240))
        self.assertEqual(streams[0]['nb_read_frames'], '20')
        pixels = self.rgb(output)
        left = (120 * 128 + 16) * 3
        right = (120 * 128 + 112) * 3
        self.assertGreater(pixels[left], 220)
        self.assertLess(pixels[left + 2], 30)
        self.assertGreater(pixels[right + 2], 220)
        self.assertLess(pixels[right], 30)
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(output),
                        '-f', 'null', '-'], check=True, stderr=subprocess.PIPE)

    def test_default_export_preserves_source_rate_and_explicit_cap_remains_a_cap(self):
        directory = tempfile.TemporaryDirectory(prefix='high rate input ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'sixty.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(FIXTURE), '-r', '60',
            '-c:v', 'libx264', '-c:a', 'copy', str(source)], check=True)
        def frames(file):
            streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
                '-count_frames', '-show_streams', '-of', 'json', str(file)]))['streams']
            return int(next(s for s in streams if s['codec_type'] == 'video')['nb_read_frames'])
        self.assertEqual(frames(source), 60)
        for cap, expected in [(None, 60), (24, 24), (120, 60)]:
            code, events = self.invoke(args=dict(videoClips=[dict(inputPath=str(source))],
                maxFrameRate=cap))
            self.assertEqual(code, 0, events)
            self.assertEqual(frames(Path(events[-1]['value']['path'])), expected)

    def test_last_thumbnail_uses_final_video_frame_when_audio_is_longer(self):
        directory = tempfile.TemporaryDirectory(prefix='unequal tracks ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'long-audio.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi',
            '-i', 'color=red:s=128x240:r=20:d=0.5', '-f', 'lavfi',
            '-i', 'color=blue:s=128x240:r=20:d=0.5', '-f', 'lavfi',
            '-i', 'sine=frequency=440:duration=2', '-filter_complex',
            '[0:v][1:v]concat=n=2:v=1:a=0[video]', '-map', '[video]', '-map', '2:a:0',
            '-c:v', 'libx264', '-c:a', 'aac', str(source)], check=True)
        code, metadata = self.invoke('getMetadata', {'inputPath': str(source)})
        self.assertEqual(code, 0, metadata)
        duration = metadata[-1]['value']['duration']
        self.assertAlmostEqual(duration, 2000, delta=50)
        args = dict(inputPath=str(source), timestamps=[duration * 1000],
            lastFrameTolerance=True, outputWidth=64, outputHeight=120,
            boxFit='contain', outputFormat='png')
        code, events = self.invoke('getThumbnails', args)
        self.assertEqual(code, 0, events)
        actual = self.rgb(Path(events[-1]['value'][0]['path']))
        # The final picture is blue; audio continues after video EOS.
        expected = subprocess.check_output(['ffmpeg', '-v', 'error', '-ss', '0.95',
            '-i', str(source), '-vf', 'scale=64:120', '-frames:v', '1',
            '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])
        self.assertEqual(len(actual), len(expected))
        self.assertGreater(len(actual), 0)
        center = (60 * 64 + 32) * 3
        self.assertLess(actual[center], 20)
        self.assertGreater(actual[center + 2], 200)
        for x, y in [(16, 30), (48, 30), (16, 90), (48, 90)]:
            for index in range(3):
                offset = (y * 64 + x) * 3 + index
                self.assertAlmostEqual(actual[offset], expected[offset], delta=8)

    def test_thumbnails_handle_timestamps_past_last_video_frame_when_audio_is_longer(self):
        directory = tempfile.TemporaryDirectory(prefix='late thumb seek ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'long-audio.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi',
            '-i', 'color=red:s=128x240:r=20:d=0.5', '-f', 'lavfi',
            '-i', 'color=blue:s=128x240:r=20:d=0.5', '-f', 'lavfi',
            '-i', 'sine=frequency=440:duration=2', '-filter_complex',
            '[0:v][1:v]concat=n=2:v=1:a=0[video]', '-map', '[video]', '-map', '2:a:0',
            '-c:v', 'libx264', '-c:a', 'aac', str(source)], check=True)
        base_args = dict(inputPath=str(source), timestamps=[250000, 1500000, 750000],
            outputWidth=64, outputHeight=120, boxFit='contain', outputFormat='png')
        code, events = self.invoke('getThumbnails', base_args)
        self.assertEqual(code, 0, events)
        entries = events[-1]['value']
        self.assertEqual(len(entries), 3)
        self.assertIsNotNone(entries[0])
        self.assertIsNone(entries[1])
        self.assertIsNotNone(entries[2])
        red = self.rgb(Path(entries[0]['path']))
        blue = self.rgb(Path(entries[2]['path']))
        self.assertGreater(red[0], 200)
        self.assertGreater(blue[2], 200)

        streamed = []
        code, events = self.invoke(
            'startThumbnailStream',
            base_args,
            on_data=lambda value: streamed.append((value['indices'], self.rgb(Path(value['path'])))),
        )
        self.assertEqual(code, 0, events)
        self.assertEqual([indices for indices, _ in streamed], [[0], [2]])
        self.assertGreater(streamed[0][1][0], 200)
        self.assertGreater(streamed[1][1][2], 200)

    def test_anamorphic_input_preserves_display_geometry(self):
        directory = tempfile.TemporaryDirectory(prefix='anamorphic input ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'anamorphic.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(FIXTURE),
            '-vf', 'setsar=2/1', '-c:v', 'libx264', '-c:a', 'copy', str(source)], check=True)
        code, events = self.invoke('getMetadata', {'inputPath': str(source)})
        self.assertEqual(code, 0, events)
        self.assertEqual((events[-1]['value']['width'], events[-1]['value']['height']), (256, 240))
        for method in ['getThumbnails', 'startFrameStream']:
            frames = []
            args = dict(inputPath=str(source), outputWidth=64, outputHeight=64)
            if method == 'getThumbnails':
                args.update(timestamps=[250000], outputFormat='png', boxFit='contain')
            else:
                args.update(startUs=0, endUs=1000000, maxFrameRate=1)
            code, events = self.invoke(method, args, on_data=lambda frame: frames.append(frame.copy()))
            self.assertEqual(code, 0, events)
            if method == 'getThumbnails':
                decoded = self.rgb(Path(events[-1]['value'][0]['path']))
                self.assertEqual(len(decoded), 64 * 60 * 3)
            else:
                self.assertTrue(frames)
                self.assertEqual((frames[0]['width'], frames[0]['height']), (64, 60))
        code, events = self.invoke(args=dict(videoClips=[dict(inputPath=str(source))]))
        self.assertEqual(code, 0, events)
        streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-show_streams', '-of', 'json', events[-1]['value']['path']]))['streams']
        video = next(s for s in streams if s['codec_type'] == 'video')
        self.assertEqual((video['width'], video['height']), (256, 240))
        self.assertEqual(video['sample_aspect_ratio'], '1:1')
        self.assertEqual(video['display_aspect_ratio'], '16:15')

    def test_requested_network_optimization_moves_metadata_before_media(self):
        code, events = self.invoke(args={
            'videoClips': [{'inputPath': str(FIXTURE), 'startUs': 250000, 'endUs': 750000}],
            'maxFrameRate': 20, 'shouldOptimizeForNetworkUse': True,
        })
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        data = output.read_bytes()
        self.assertLess(data.index(b'moov'), data.index(b'mdat'))
        code, checked = self.invoke('getMetadata', {
            'inputPath': str(output), 'checkStreamingOptimization': True,
        })
        self.assertEqual(code, 0, checked)
        self.assertTrue(checked[-1]['value']['isOptimizedForStreaming'])
        subprocess.run(['ffmpeg', '-v', 'error', '-i', str(output), '-f', 'null', '-'],
                       check=True, stderr=subprocess.PIPE)

    def test_rotated_input_uses_its_display_canvas(self):
        directory = tempfile.TemporaryDirectory(prefix='rotated source ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'rotated.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-display_rotation:v:0', '90',
                        '-i', str(FIXTURE), '-c', 'copy', str(source)], check=True)
        encoded = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-show_entries', 'stream_side_data=rotation', '-of', 'json', str(source)]))
        rotations = [side['rotation'] for stream in encoded['streams']
            for side in stream.get('side_data_list', []) if 'rotation' in side]
        self.assertEqual(rotations, [90])
        code, events = self.invoke('getMetadata', {'inputPath': str(source)})
        self.assertEqual(code, 0, events)
        self.assertEqual((events[-1]['value']['width'], events[-1]['value']['height']), (240, 128))
        code, thumbs = self.invoke('getThumbnails', {
            'inputPath': str(source), 'timestamps': [250000], 'outputWidth': 64,
            'outputHeight': 64, 'outputFormat': 'png', 'boxFit': 'contain',
        })
        self.assertEqual(code, 0, thumbs)
        actual = self.rgb(Path(thumbs[-1]['value'][0]['path']))
        expected = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(source),
            '-vf', 'scale=64:34', '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])
        self.assertEqual(len(actual), 64 * 34 * 3)
        for x, y in [(8, 4), (56, 4), (8, 28), (56, 28)]:
            offset = (y * 64 + x) * 3
            for index in range(3):
                self.assertAlmostEqual(actual[offset + index], expected[offset + index], delta=8)
        code, events = self.invoke(args={
            'videoClips': [{'inputPath': str(source), 'startUs': 250000, 'endUs': 750000}],
            'maxFrameRate': 20,
        })
        self.assertEqual(code, 0, events)
        output = Path(events[-1]['value']['path'])
        data = json.loads(subprocess.check_output([
            'ffprobe', '-v', 'error', '-show_streams', '-of', 'json', str(output)]))
        video = next(s for s in data['streams'] if s['codec_type'] == 'video')
        self.assertEqual((video['width'], video['height']), (240, 128))
        def frame(file):
            return subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(file),
                '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])
        expected, actual = frame(source), frame(output)
        self.assertEqual(len(actual), 240 * 128 * 3)
        for x, y in [(30, 16), (210, 16), (30, 112), (210, 112)]:
            offset = (y * 240 + x) * 3
            for index in range(3):
                self.assertAlmostEqual(actual[offset + index], expected[offset + index], delta=20)

    def test_trim_flip_preserves_real_video_and_audio(self):
        code, events = self.invoke(args={
            "videoClips": [{"inputPath": str(FIXTURE), "startUs": 250000,
                            "endUs": 750000}],
            "flipX": True, "enableAudio": True, "maxFrameRate": 20,
        })
        self.assertEqual(code, 0, events)
        self.assertEqual(events[-1]["event"], "result")
        output = Path(events[-1]["value"]["path"])
        self.assertEqual(output.parent, Path(self.directory.name))
        streams = json.loads(subprocess.check_output([
            "ffprobe", "-v", "error", "-count_frames", "-show_streams",
            "-show_format", "-of", "json", str(output),
        ]))
        video = next(s for s in streams["streams"] if s["codec_type"] == "video")
        audio = next(s for s in streams["streams"] if s["codec_type"] == "audio")
        self.assertEqual((video["codec_name"], video["width"], video["height"]),
                         ("h264", 128, 240))
        self.assertEqual(video["nb_read_frames"], "10")
        self.assertEqual(audio["codec_name"], "aac")
        self.assertAlmostEqual(float(streams["format"]["duration"]), 0.5, delta=0.06)
        pixels = subprocess.check_output([
            "ffmpeg", "-v", "error", "-i", str(output), "-frames:v", "1",
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-",
        ])
        def pixel(x, y):
            start = (y * 128 + x) * 3
            return tuple(pixels[start:start + 3])
        left, right = pixel(16, 120), pixel(112, 120)
        self.assertGreater(left[2], 220, (left, right))
        self.assertLess(left[0], 30)
        self.assertGreater(right[0], 220)
        self.assertLess(right[2], 30)
        samples = subprocess.check_output([
            "ffmpeg", "-v", "error", "-i", str(output), "-vn",
            "-f", "s16le", "-ac", "1", "-ar", "16000", "-",
        ])
        import array
        audio_samples = array.array("h", samples)
        rms = (sum(float(x) ** 2 for x in audio_samples) / len(audio_samples)) ** 0.5
        self.assertGreater(rms, 100)
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(output),
                        "-f", "null", "-"], check=True, stderr=subprocess.PIPE)


    def moving_fixture(self):
        directory = tempfile.TemporaryDirectory(prefix='changing frames ')
        self.addCleanup(directory.cleanup)
        output = Path(directory.name) / 'changing.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i',
            'color=red:s=128x240:r=10:d=0.5', '-f', 'lavfi', '-i',
            'color=blue:s=128x240:r=10:d=0.5', '-filter_complex',
            '[0:v][1:v]concat=n=2:v=1:a=0', '-c:v', 'libx264', str(output)], check=True)
        return output

    @staticmethod
    def rgb(file):
        return subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(file),
            '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])

    def test_thumbnail_seeks_requested_time_and_uses_contain_dimensions(self):
        source = self.moving_fixture()
        code, events = self.invoke('getThumbnails', {
            'inputPath': str(source), 'timestamps': [100000, 800000],
            'outputWidth': 64, 'outputHeight': 64, 'outputFormat': 'png',
            'boxFit': 'contain', 'jpegQuality': 90,
        })
        self.assertEqual(code, 0, events)
        files = [Path(value['path']) for value in events[-1]['value']]
        self.assertEqual(len(files), 2)
        for file in files:
            probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
                '-show_streams', '-of', 'json', str(file)]))['streams'][0]
            self.assertEqual((probe['width'], probe['height']), (34, 64))
        red, blue = [self.rgb(file) for file in files]
        self.assertGreater(red[0], 220)
        self.assertLess(red[2], 30)
        self.assertGreater(blue[2], 220)
        self.assertLess(blue[0], 30)

    def test_thumbnail_cover_matches_sdk_scaled_aspect_and_jpeg(self):
        code, events = self.invoke('getThumbnails', {
            'inputPath': str(FIXTURE), 'timestamps': [250000],
            'outputWidth': 64, 'outputHeight': 64, 'outputFormat': 'jpeg',
            'boxFit': 'cover', 'jpegQuality': 75,
        })
        self.assertEqual(code, 0, events)
        file = Path(events[-1]['value'][0]['path'])
        probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
            '-show_streams', '-of', 'json', str(file)]))['streams'][0]
        self.assertEqual((probe['codec_name'], probe['width'], probe['height']),
                         ('mjpeg', 64, 120))
        pixels = self.rgb(file)
        self.assertGreater(pixels[(60 * 64 + 8) * 3], 220)
        self.assertGreater(pixels[(60 * 64 + 56) * 3 + 2], 220)

    def test_thumbnail_stream_reuses_file_only_after_acknowledged_consumption(self):
        source = self.moving_fixture()
        frames = []
        def consume(value):
            file = Path(value['path'])
            self.assertEqual(file.parent, Path(self.directory.name))
            frames.append((value, self.rgb(file)))
        code, events = self.invoke('startThumbnailStream', {
            'inputPath': str(source), 'timestamps': [100000, 800000],
            'outputWidth': 64, 'outputHeight': 64, 'outputFormat': 'png',
            'boxFit': 'contain', 'jpegQuality': 90,
        }, on_data=consume)
        self.assertEqual(code, 0, events)
        self.assertEqual([v['indices'] for v, _ in frames], [[0], [1]])
        self.assertEqual([v['progress'] for v, _ in frames], [0.5, 1.0])
        self.assertEqual(frames[0][0]['path'], frames[1][0]['path'])
        self.assertGreater(frames[0][1][0], 220)
        self.assertGreater(frames[1][1][2], 220)

    def test_luma_stream_has_real_pts_tight_rows_range_and_rate_limit(self):
        source = self.moving_fixture()
        frames = []
        def consume(value):
            frames.append((value, Path(value['path']).read_bytes()))
        code, events = self.invoke('startFrameStream', {
            'inputPath': str(source), 'outputWidth': 63, 'outputHeight': 63,
            'startUs': 200000, 'endUs': 900000, 'maxFrameRate': 5,
        }, on_data=consume)
        self.assertEqual(code, 0, events)
        self.assertEqual([v['ptsUs'] for v, _ in frames], [200000, 400000, 600000, 800000])
        for value, pixels in frames:
            self.assertEqual((value['width'], value['height']), (33, 63))
            self.assertEqual(len(pixels), 33 * 63)
        self.assertGreater(frames[0][1][0], frames[-1][1][0] + 20, [(min(p), max(p), p[len(p)//2]) for _, p in frames])

    def test_unacknowledged_stream_frame_cannot_be_reused_and_future_ack_is_rejected(self):
        directory = tempfile.TemporaryDirectory(prefix='leased native frame ')
        self.addCleanup(directory.cleanup)
        child = subprocess.Popen([str(WORKER)], stdin=subprocess.PIPE,
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        self.addCleanup(self.stop, child)
        request = dict(protocol=1, method='startThumbnailStream',
            workingDirectory=directory.name, arguments=dict(inputPath=str(FIXTURE),
            timestamps=[100000, 800000], outputWidth=64, outputHeight=64,
            outputFormat='png', boxFit='contain'))
        child.stdin.write(json.dumps(request) + '\n')
        child.stdin.flush()
        lines = queue.Queue()
        def read_lines():
            for line in child.stdout:
                lines.put(json.loads(line))
        reader = threading.Thread(target=read_lines, daemon=True)
        reader.start()
        first = lines.get(timeout=30)
        self.assertEqual((first['event'], first['sequence']), ('data', 1))
        file = Path(first['value']['path'])
        original = file.read_bytes()
        self.assertGreater(len(original), 0)
        # This is a bounded assertion of protocol quiescence, not a wait for
        # decoding to finish: no second event is legal before this ACK.
        with self.assertRaises(queue.Empty):
            lines.get(timeout=0.2)
        self.assertEqual(file.read_bytes(), original)
        child.stdin.write(json.dumps(dict(protocol=1, ack=2)) + '\n')
        child.stdin.flush()
        self.assertEqual(child.wait(timeout=5), 2)
        reader.join(timeout=1)
        self.assertFalse(reader.is_alive())
        self.assertEqual(file.read_bytes(), original)

    def test_reader_rejects_invalid_size_and_range_before_writing(self):
        for patch in [{'outputWidth': 0}, {'endUs': 2, 'startUs': 4},
                      {'maxFrameRate': -1}]:
            code, events = self.invoke('startFrameStream', dict(dict(inputPath=str(FIXTURE), outputWidth=64, outputHeight=64), **patch))
            self.assertNotEqual(code, 0)
            self.assertEqual(events[-1]['value'], 'request')
            self.assertEqual(list(Path(self.directory.name).iterdir()), [])

    def test_unlisted_codec_decoder_is_demoted(self):
        directory = tempfile.TemporaryDirectory(prefix='disallowed codec ')
        self.addCleanup(directory.cleanup)
        source = Path(directory.name) / 'mpeg2.mkv'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi',
            '-i', 'color=red:s=128x128:r=10:d=0.5', '-c:v', 'mpeg2video',
            '-an', str(source)], check=True)
        code, events = self.invoke('getThumbnails', {
            'inputPath': str(source), 'timestamps': [100000],
            'outputWidth': 64, 'outputHeight': 64, 'outputFormat': 'png',
            'boxFit': 'contain',
        })
        self.assertNotEqual(code, 0)
        self.assertEqual(events[-1]['value'], 'decoder')
        self.assertEqual(list(Path(self.directory.name).iterdir()), [])


if __name__ == "__main__":
    unittest.main()
