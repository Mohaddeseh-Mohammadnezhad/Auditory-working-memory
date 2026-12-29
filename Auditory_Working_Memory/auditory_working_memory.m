% Auditory Working Memory Discrimination Experiment
clear all;
clc;

% example of codition
p.ScreenDistance = 30;  % in inches
p.ScreenHeight = 15;    % in inches
p.ScreenGamma = 2;  % from monitor calibration
p.maxLuminance = 100; % from monitor calibration
p.ScreenBackground = 0.5; 

Screen('Preference', 'SkipSyncTests', 0);

% Open a white screen
[wPtr, rect] = Screen('OpenWindow', max(Screen('screens')), [255 255 255]);

%% Parameters
ScreenColor = [255 255 255];

% Parameters of WhiteNoise
Fs = 44100;
duration = 0.4;
NumSample = Fs * duration;

% Green Square
Distance = 50;
greenColor = [0 150 0];

% Delay times (2, 4, or 6 seconds)
Delays = [2, 4, 6];

% Parameter of Red square
redColor = [150 0 0];

% Parameters of Beep
BeepFrequency = 6000;
BeepDuration = 0.2;

% Colors for each delay condition
colors = {'r', 'g', 'b'};

%% Initialize response data collection
% Nominal digital intensity levels (not calibrated dB SPL)
Sa_IntensityLevels = [68, 71, 74, 78, 81, 84];

% Calculate differences (Sb-Sa)
SbIntensity = 76;  % Fixed Sb intensity
Differences = SbIntensity - Sa_IntensityLevels;  % Calculate differences

ResponseS = zeros(length(Differences), length(Delays)); % For storing S key responses
Trials = zeros(length(Differences), length(Delays)); % For counting trials per condition

%% Initialize audio properly
% Initialize PsychPortAudio once
InitializePsychSound(1);

% Open an audio device for playback
Schn = PsychPortAudio('Open', [], 1, 1, Fs, 2);

%% Step 1: Instruction and Show white screen for 250 ms after pressing 'Space'
% Instruction
DrawFormattedText(wPtr, 'S: first louder | K: second louder. Press SPACE to start.', 'Center', 'Center', [0,0,0]);
Screen('TextSize', wPtr, 20);
Screen('Flip', wPtr);

% Initialize the keyboard key names
KbName('UnifyKeyNames');

% Define the keys
spaceKey = KbName('space');
SKey = KbName('s');
KKey = KbName('k');
escapeKey = KbName('ESCAPE');

% Wait for the space key press
keyIsDown = 0;
while ~keyIsDown
    [keyIsDown, ~, keyCode] = KbCheck;
    if keyCode(escapeKey)
        PsychPortAudio('Close', Schn);
        Screen('CloseAll');
        return;
    elseif keyCode(spaceKey)
        break;
    end
    keyIsDown = 0; % Reset for next check
end

% Show white screen for 250ms
Screen('FillRect', wPtr, ScreenColor, rect);
Screen('Flip', wPtr);
WaitSecs(0.25);

%% Run through all combinations of intensity differences and delays
repetitions = 1; % Increase for more trials per condition
trialSequence = [];
for diff_idx = 1:length(Differences)
    for delay_idx = 1:length(Delays)
        for r = 1:repetitions
            trialSequence = [trialSequence; diff_idx delay_idx];
        end
    end
end
trialSequence = trialSequence(randperm(size(trialSequence,1)), :);
responseData = nan(size(trialSequence,1), 4);

for trial = 1:size(trialSequence,1)
        diff_idx = trialSequence(trial,1);
        delay_idx = trialSequence(trial,2);
        Sa_Intensity = Sa_IntensityLevels(diff_idx);
        currentDelay = Delays(delay_idx);

        % Generate new white noise for each trial
        SaNoise_base = randn(1, NumSample);
        SbNoise_base = randn(1, NumSample);
        
        % Normalize the white noise and set the relative amplitudes
        SaNoise_base = SaNoise_base / sqrt(mean(SaNoise_base.^2));
        SbNoise_base = SbNoise_base / sqrt(mean(SbNoise_base.^2));
        SaNoise = SaNoise_base * 0.01 * 10^((Sa_Intensity - SbIntensity) / 20);
        SbNoise = SbNoise_base * 0.01;
        
        % Check the digital peak before playing the sounds
        if max(abs([SaNoise SbNoise])) > 0.2
            PsychPortAudio('Close', Schn);
            Screen('CloseAll');
            error('Digital amplitude is too high.');
        end

        % Make stereo sounds (duplicate mono to both channels)
        SaStereo = [SaNoise; SaNoise];
        SbStereo = [SbNoise; SbNoise];
        
        %% Step 3: Play Sa sound and show green square
        % Green square at the left side
        G_SquareRect = [rect(3)/4 - Distance, rect(4)/2 - Distance, rect(3)/4 + Distance, rect(4)/2 + Distance];
        Screen('FillRect', wPtr, greenColor, G_SquareRect);
        Screen('Flip', wPtr);
        
        % Play Audio (Sa) Stimulus
        PsychPortAudio('FillBuffer', Schn, SaStereo);
        PsychPortAudio('Start', Schn, 1, 0, 1);
        PsychPortAudio('Stop', Schn, 1);
        
        % Keep green square and display "Wait"
        Screen('FillRect', wPtr, ScreenColor, rect);
        Screen('FillRect', wPtr, greenColor, G_SquareRect);
        DrawFormattedText(wPtr, 'Wait!', 'Center', 'Center', [150, 0, 0]);
        Screen('TextSize', wPtr, 24);
        Screen('Flip', wPtr);
        
        % Wait for the current delay duration
        WaitSecs(currentDelay);
        
        %% Step 4: Play Sb sound and show red square
        % Keep green square and add red square
        Screen('FillRect', wPtr, ScreenColor, rect);
        Screen('FillRect', wPtr, greenColor, G_SquareRect);
        
        % Red square at right side
        R_SquareRect = [rect(3)*3/4 - Distance, rect(4)/2 - Distance, rect(3)*3/4 + Distance, rect(4)/2 + Distance];
        Screen('FillRect', wPtr, redColor, R_SquareRect);
        Screen('Flip', wPtr);
        
        % Play Audio (Sb) Stimulus
        PsychPortAudio('FillBuffer', Schn, SbStereo);
        PsychPortAudio('Start', Schn, 1, 0, 1);
        PsychPortAudio('Stop', Schn, 1);
        
        % Wait for 250 ms
        WaitSecs(0.25);
        
        %% Step 5: Play a 6 kHz beep for 200 ms
        % Create the beep and make it stereo
        beepSound = 0.01 * MakeBeep(BeepFrequency, BeepDuration, Fs);
        beepStereo = [beepSound; beepSound];
        
        % Play the beep
        PsychPortAudio('FillBuffer', Schn, beepStereo);
        PsychPortAudio('Start', Schn, 1, 0, 1);
        PsychPortAudio('Stop', Schn, 1);
        
        %% Step 6: Collect response (S or K key)
        % Keep showing the squares during response collection
        Screen('FillRect', wPtr, ScreenColor, rect);
        Screen('FillRect', wPtr, greenColor, G_SquareRect);
        Screen('FillRect', wPtr, redColor, R_SquareRect);
        Screen('TextSize', wPtr, 24);
        DrawFormattedText(wPtr, 'S: First sound louder | K: Second sound louder', 'Center', rect(4)*0.8, [0, 0, 0]);
        Screen('Flip', wPtr);
        
        % Get response
        KbReleaseWait;
        keyIsDown = 0;
        correctResponse = false;
        responseKey = 0;
        
        while ~keyIsDown
            [keyIsDown, ~, keyCode] = KbCheck;
            if keyCode(escapeKey)
                PsychPortAudio('Close', Schn);
                Screen('CloseAll');
                return;
            elseif keyCode(SKey) && ~keyCode(KKey)
                responseKey = 1; % S key
                correctResponse = (Sa_Intensity > SbIntensity);
                keyIsDown = 1;
            elseif keyCode(KKey) && ~keyCode(SKey)
                responseKey = 2; % K key
                correctResponse = (Sa_Intensity < SbIntensity);
                keyIsDown = 1;
            else
                keyIsDown = 0;
            end
        end
        
        % Record response
        responseData(trial,:) = [Differences(diff_idx), currentDelay, responseKey, correctResponse];
        Trials(diff_idx, delay_idx) = Trials(diff_idx, delay_idx) + 1;
        if responseKey == 1
            ResponseS(diff_idx, delay_idx) = ResponseS(diff_idx, delay_idx) + 1;
        end
        
        %% Step 7: Provide feedback
        Screen('FillRect', wPtr, ScreenColor, rect);
        Screen('TextSize', wPtr, 30);
        
        if correctResponse
            DrawFormattedText(wPtr, 'Correct!', 'Center', 'Center', [0, 150, 0]);
        else
            DrawFormattedText(wPtr, 'Incorrect', 'Center', 'Center', [150, 0, 0]);
        end
        
        Screen('Flip', wPtr);
        WaitSecs(1); % Show feedback for 1 second
        
        if trial < size(trialSequence,1)
        % Show instruction for next trial
        DrawFormattedText(wPtr, 'Press SPACE for next trial.', 'Center', 'Center', [0,0,0]);
        Screen('Flip', wPtr);
        
        % Wait for space key press
        KbReleaseWait;
        keyIsDown = 0;
        while ~keyIsDown
            [keyIsDown, ~, keyCode] = KbCheck;
            if keyCode(escapeKey)
                PsychPortAudio('Close', Schn);
                Screen('CloseAll');
                return;
            elseif keyCode(spaceKey)
                break;
            end
            keyIsDown = 0; % Reset for next check
            WaitSecs(0.01); % Add a small delay to prevent CPU overload
        end
        
        % Show white screen for 250ms
        Screen('FillRect', wPtr, ScreenColor, rect);
        Screen('Flip', wPtr);
        WaitSecs(0.25);
        end
end

% Close the audio device
PsychPortAudio('Close', Schn);
Screen('CloseAll');

% Columns: level difference, delay, response (1=S, 2=K), correct
save('auditory_results.mat', 'responseData', 'ResponseS', 'Trials');

%% Step 8: Plot results
% Calculate proportion of S responses
ProportionS = ResponseS ./ Trials * 100;

% Create figure
figure;
hold on;

% Plot for each delay condition
for i = 1:length(Delays)
    plot(Differences, ProportionS(:, i), 'o-', 'Color', colors{i}, 'LineWidth', 2, 'DisplayName', ['Delay = ' num2str(Delays(i)) 's']);
end

% Add labels and legend
xlabel('Sb - Sa Difference (dB)');
ylabel('Proportion of "S" Responses (%)');
title('Auditory Discrimination Results');
legend('show');
grid on;

% Close screen at the end
Screen('CloseAll');
