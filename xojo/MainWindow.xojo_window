#tag DesktopWindow
Begin DesktopWindow MainWindow
   Backdrop        =   0
   BackgroundColor =   &cFFFFFF00
   Composite       =   False
   DefaultLocation =   2
   FullScreen      =   False
   HasBackgroundColor=   False
   HasCloseButton  =   True
   HasFullScreenButton=   True
   HasMaximizeButton=   True
   HasMinimizeButton=   True
   HasTitleBar     =   True
   Height          =   444
   ImplicitInstance=   True
   MacProcID       =   0
   MaximumHeight   =   32000
   MaximumWidth    =   32000
   MenuBar         =   349556735
   MenuBarVisible  =   True
   MinimumHeight   =   400
   MinimumWidth    =   860
   Resizeable      =   True
   Title           =   "Monorank"
   Type            =   0
   Visible         =   True
   Width           =   1080
   Begin DesktopPopupMenu PlayersMenu
      AllowAutoDeactivate=   True
      Bold            =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      InitialValue    =   "You play White\nYou play Black\nTwo players"
      Italic          =   False
      Left            =   20
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      Scope           =   2
      SelectedRowIndex=   0
      TabIndex        =   0
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   "Who plays. Changing this starts a new game."
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   150
   End
   Begin DesktopPopupMenu LevelMenu
      AllowAutoDeactivate=   True
      Bold            =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      InitialValue    =   "Easy\nMedium\nHard"
      Italic          =   False
      Left            =   180
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      Scope           =   2
      SelectedRowIndex=   1
      TabIndex        =   1
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   "How strong the computer is"
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   100
   End
   Begin DesktopButton NewGameButton
      AllowAutoDeactivate=   True
      Bold            =   False
      Cancel          =   False
      Caption         =   "New Game"
      Default         =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   300
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      MacButtonStyle  =   0
      Scope           =   2
      TabIndex        =   2
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   96
   End
   Begin DesktopButton UndoButton
      AllowAutoDeactivate=   True
      Bold            =   False
      Cancel          =   False
      Caption         =   "Undo"
      Default         =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   406
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      MacButtonStyle  =   0
      Scope           =   2
      TabIndex        =   3
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   80
   End
   Begin DesktopButton HintButton
      AllowAutoDeactivate=   True
      Bold            =   False
      Cancel          =   False
      Caption         =   "Hint"
      Default         =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   496
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      MacButtonStyle  =   0
      Scope           =   2
      TabIndex        =   4
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   80
   End
   Begin DesktopButton RulesButton
      AllowAutoDeactivate=   True
      Bold            =   False
      Cancel          =   False
      Caption         =   "How to Play"
      Default         =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   834
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   False
      LockRight       =   True
      LockTop         =   True
      MacButtonStyle  =   0
      Scope           =   2
      TabIndex        =   5
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   100
   End
   Begin DesktopButton TipsButton
      AllowAutoDeactivate=   True
      Bold            =   False
      Cancel          =   False
      Caption         =   "Strategy Tips"
      Default         =   False
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   944
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   False
      LockRight       =   True
      LockTop         =   True
      MacButtonStyle  =   0
      Scope           =   2
      TabIndex        =   6
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   18
      Transparent     =   False
      Underline       =   False
      Visible         =   True
      Width           =   116
   End
   Begin DesktopCheckBox AttacksCheckBox
      AllowAutoDeactivate=   True
      Bold            =   False
      Caption         =   "Mark squares the opponent attacks"
      Enabled         =   True
      FontName        =   "System"
      FontSize        =   0.0
      FontUnit        =   0
      Height          =   20
      Index           =   -2147483648
      InitialParent   =   ""
      Italic          =   False
      Left            =   20
      LockBottom      =   False
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   False
      LockTop         =   True
      Scope           =   2
      TabIndex        =   7
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   50
      Transparent     =   False
      Underline       =   False
      Value           =   False
      Visible         =   True
      VisualState     =   0
      Width           =   320
   End
   Begin GameCanvas BoardView
      AllowAutoDeactivate=   True
      AllowFocus      =   False
      AllowFocusRing  =   True
      AllowTabs       =   False
      Backdrop        =   0
      Enabled         =   True
      Height          =   360
      Index           =   -2147483648
      InitialParent   =   ""
      Left            =   0
      LockBottom      =   True
      LockedInPosition=   False
      LockLeft        =   True
      LockRight       =   True
      LockTop         =   True
      Scope           =   2
      ShowAttacks     =   False
      TabIndex        =   8
      TabPanelIndex   =   0
      TabStop         =   True
      Tooltip         =   ""
      Top             =   84
      Transparent     =   False
      Visible         =   True
      Width           =   1080
   End
   Begin Timer ThinkTimer
      Enabled         =   True
      Index           =   -2147483648
      LockedInPosition=   False
      Mode            =   2
      Period          =   50
      Scope           =   2
      TabPanelIndex   =   0
   End
End
#tag EndDesktopWindow

#tag WindowCode
	#tag Event
		Sub Closing()
		  StopThinking
		End Sub
	#tag EndEvent

	#tag Event
		Sub Opening()
		  mGame = New ChessGame
		  BoardView.Game = mGame
		  UpdateDisplay
		End Sub
	#tag EndEvent


	#tag MenuHandler
		Function EditUndo() As Boolean Handles EditUndo.Action
		  TakeBackMove
		  Return True
		End Function
	#tag EndMenuHandler

	#tag MenuHandler
		Function GameHint() As Boolean Handles GameHint.Action
		  AskForHint
		  Return True
		End Function
	#tag EndMenuHandler

	#tag MenuHandler
		Function GameNew() As Boolean Handles GameNew.Action
		  StartNewGame
		  Return True
		End Function
	#tag EndMenuHandler

	#tag MenuHandler
		Function HelpRules() As Boolean Handles HelpRules.Action
		  HelpWindow.ShowRules
		  Return True
		End Function
	#tag EndMenuHandler

	#tag MenuHandler
		Function HelpTips() As Boolean Handles HelpTips.Action
		  HelpWindow.ShowTips
		  Return True
		End Function
	#tag EndMenuHandler


	#tag Method, Flags = &h21, Description = 5374617274732061206E65772067616D652077697468207468652063686F73656E20706C61796572732E
		Private Sub StartNewGame()
		  // The menus can call this while the window is still opening.
		  If mGame = Nil Then Return
		  StopThinking
		  Select Case PlayersMenu.SelectedRowIndex
		  Case 0
		    mGame.PlayerSide = Engine.kWhite
		  Case 1
		    mGame.PlayerSide = Engine.kBlack
		  Case 2
		    mGame.PlayerSide = 0
		  End Select
		  Var noMoves() As Integer
		  mGame.Replay(noMoves)
		  UpdateDisplay
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 54616B6573206261636B20746865206C617374206D6F76652C20616E642074686520636F6D7075746572277320616E7377657220746F2069742E
		Private Sub TakeBackMove()
		  If mGame.History.Count = 0 Then Return
		  StopThinking
		  mGame.TakeBack
		  UpdateDisplay
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 41736B732074686520636F6D7075746572207768617420697420776F756C6420706C61792E
		Private Sub AskForHint()
		  If Not mGame.CanPlay Or mPlayer <> Nil Then Return
		  mGame.ClearSelection
		  // As deep as it gets in 0.7 seconds.
		  StartThinking(20, 700, 1)
		  mPlayer.IsHint = True
		  mReadyTicks = 0
		  UpdateDisplay
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 506C6179732061206D6F766520666F722065697468657220736964652E
		Private Sub PlayMove(packedMove As Integer)
		  StopThinking
		  mGame.PlayMove(packedMove)
		  UpdateDisplay
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4272696E6773207468652077696E646F7720757020746F20646174652C20616E64207374617274732074686520636F6D707574657220696620697420697320697473207475726E2E
		Private Sub UpdateDisplay()
		  If mGame.IsComputerTurn And mPlayer = Nil Then
		    // The levels. See ComputerPlayer.Constructor for the numbers.
		    Select Case LevelMenu.SelectedRowIndex
		    Case 0
		      StartThinking(1, 0, 90)
		    Case 1
		      StartThinking(3, 0, 20)
		    Else
		      StartThinking(20, 1200, 3)
		    End Select
		    // Wait at least a third of a second, so the player's own move is seen.
		    mReadyTicks = System.Ticks + 20
		  End If
		  
		  UndoButton.Enabled = mGame.History.Count > 0
		  HintButton.Enabled = mGame.CanPlay And mPlayer = Nil
		  LevelMenu.Enabled = mGame.PlayerSide <> 0
		  BoardView.Refresh
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 53746172747320612073656172636820696E20746865206261636B67726F756E642E
		Private Sub StartThinking(maxDepth As Integer, timeLimitMS As Integer, noise As Double)
		  mPlayer = New ComputerPlayer(mGame.Position, mGame.Seen, maxDepth, timeLimitMS, noise)
		  mPlayer.Start
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4162616E646F6E73207468652073656172636820746861742069732072756E6E696E672C206966207468657265206973206F6E652E
		Private Sub StopThinking()
		  If mPlayer <> Nil Then mPlayer.Cancel
		  mPlayer = Nil
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 557365732074686520616E73776572206F662074686520736561726368206F6E63652069742069732072656164792E
		Private Sub CheckForAnswer()
		  If mPlayer = Nil Then Return
		  If Not mPlayer.IsDone Or System.Ticks < mReadyTicks Then Return
		  
		  Var answer As Integer = mPlayer.BestMove
		  Var isHint As Boolean = mPlayer.IsHint
		  mPlayer = Nil
		  If answer = Engine.kNoMove Then Return
		  
		  If isHint Then
		    mGame.ShowHint(answer)
		    UpdateDisplay
		  Else
		    PlayMove(answer)
		  End If
		End Sub
	#tag EndMethod


	#tag Note, Name = About
		The game window. It connects the parts: clicks go to mGame, GameCanvas shows
		the result, and a ComputerPlayer thread chooses the computer's moves and the
		hints. ThinkTimer looks for its answer 20 times a second.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h21
		Private mGame As ChessGame
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 5468652073656172636820746861742069732072756E6E696E672C206F72204E696C2E
		Private mPlayer As ComputerPlayer
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 546865206561726C696573742074696D6520666F722074686520636F6D70757465722773206D6F76652C20696E207469636B732E
		Private mReadyTicks As Integer
	#tag EndProperty


#tag EndWindowCode

#tag Events PlayersMenu
	#tag Event
		Sub SelectionChanged(item As DesktopMenuItem)
		  #Pragma Unused item
		  StartNewGame
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events NewGameButton
	#tag Event
		Sub Pressed()
		  StartNewGame
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events UndoButton
	#tag Event
		Sub Pressed()
		  TakeBackMove
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events HintButton
	#tag Event
		Sub Pressed()
		  AskForHint
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events RulesButton
	#tag Event
		Sub Pressed()
		  HelpWindow.ShowRules
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events TipsButton
	#tag Event
		Sub Pressed()
		  HelpWindow.ShowTips
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events AttacksCheckBox
	#tag Event
		Sub ValueChanged()
		  BoardView.ShowAttacks = Me.Value
		  BoardView.Refresh
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events BoardView
	#tag Event
		Sub ReserveClicked(kind As Integer)
		  // A click takes over from a hint that is still being worked out.
		  If Not mGame.CanPlay Then Return
		  StopThinking
		  mGame.ClickReserve(kind)
		  UpdateDisplay
		End Sub
	#tag EndEvent
	#tag Event
		Sub SquareClicked(square As Integer)
		  If Not mGame.CanPlay Then Return
		  StopThinking
		  Var packedMove As Integer = mGame.ClickSquare(square)
		  If packedMove = Engine.kNoMove Then
		    UpdateDisplay
		  Else
		    PlayMove(packedMove)
		  End If
		End Sub
	#tag EndEvent
#tag EndEvents
#tag Events ThinkTimer
	#tag Event
		Sub Action()
		  CheckForAnswer
		End Sub
	#tag EndEvent
#tag EndEvents
#tag ViewBehavior
	#tag ViewProperty
		Name="HasTitleBar"
		Visible=true
		Group="Frame"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MinimumWidth"
		Visible=true
		Group="Size"
		InitialValue="64"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MinimumHeight"
		Visible=true
		Group="Size"
		InitialValue="64"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MaximumWidth"
		Visible=true
		Group="Size"
		InitialValue="32000"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MaximumHeight"
		Visible=true
		Group="Size"
		InitialValue="32000"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Type"
		Visible=true
		Group="Frame"
		InitialValue="0"
		Type="Types"
		EditorType="Enum"
		#tag EnumValues
			"0 - Document"
			"1 - Movable Modal"
			"2 - Modal Dialog"
			"3 - Floating Window"
			"4 - Plain Box"
			"5 - Shadowed Box"
			"6 - Rounded Window"
			"7 - Global Floating Window"
			"8 - Sheet Window"
			"9 - Modeless Dialog"
		#tag EndEnumValues
	#tag EndViewProperty
	#tag ViewProperty
		Name="HasCloseButton"
		Visible=true
		Group="Frame"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="HasMaximizeButton"
		Visible=true
		Group="Frame"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="HasMinimizeButton"
		Visible=true
		Group="Frame"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="HasFullScreenButton"
		Visible=true
		Group="Frame"
		InitialValue="False"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="DefaultLocation"
		Visible=true
		Group="Behavior"
		InitialValue="0"
		Type="Locations"
		EditorType="Enum"
		#tag EnumValues
			"0 - Default"
			"1 - Parent Window"
			"2 - Main Screen"
			"3 - Parent Window Screen"
			"4 - Stagger"
		#tag EndEnumValues
	#tag EndViewProperty
	#tag ViewProperty
		Name="HasBackgroundColor"
		Visible=true
		Group="Background"
		InitialValue="False"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="BackgroundColor"
		Visible=true
		Group="Background"
		InitialValue="&hFFFFFF"
		Type="ColorGroup"
		EditorType="ColorGroup"
	#tag EndViewProperty
	#tag ViewProperty
		Name="Name"
		Visible=true
		Group="ID"
		InitialValue=""
		Type="String"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Interfaces"
		Visible=true
		Group="ID"
		InitialValue=""
		Type="String"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Super"
		Visible=true
		Group="ID"
		InitialValue=""
		Type="String"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Width"
		Visible=true
		Group="Size"
		InitialValue="600"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Height"
		Visible=true
		Group="Size"
		InitialValue="400"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Title"
		Visible=true
		Group="Frame"
		InitialValue="Untitled"
		Type="String"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Resizeable"
		Visible=true
		Group="Frame"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Composite"
		Visible=false
		Group="OS X (Carbon)"
		InitialValue="False"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MacProcID"
		Visible=false
		Group="OS X (Carbon)"
		InitialValue="0"
		Type="Integer"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="ImplicitInstance"
		Visible=true
		Group="Behavior"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Visible"
		Visible=true
		Group="Behavior"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="FullScreen"
		Visible=false
		Group="Behavior"
		InitialValue="False"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="Backdrop"
		Visible=true
		Group="Background"
		InitialValue=""
		Type="Picture"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MenuBar"
		Visible=true
		Group="Menus"
		InitialValue=""
		Type="DesktopMenuBar"
		EditorType=""
	#tag EndViewProperty
	#tag ViewProperty
		Name="MenuBarVisible"
		Visible=true
		Group="Deprecated"
		InitialValue="True"
		Type="Boolean"
		EditorType=""
	#tag EndViewProperty
#tag EndViewBehavior
