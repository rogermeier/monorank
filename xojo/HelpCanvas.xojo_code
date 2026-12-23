#tag Class
Protected Class HelpCanvas
Inherits DesktopCanvas
	#tag Event
		Sub Paint(g As Graphics, areas() As Rect)
		  #Pragma Unused areas
		  
		  g.DrawingColor = Theme.Paper
		  g.FillRectangle(0, 0, g.Width, g.Height)
		  g.FontName = "System"
		  
		  mTitles.RemoveAll
		  mBodies.RemoveAll
		  mStrips.RemoveAll
		  mMarks.RemoveAll
		  If ShowTips Then
		    AddTips
		  Else
		    AddRules
		  End If
		  
		  Var columns As Integer = 3
		  Var columnWidth As Double = (g.Width - kGap * (columns + 1)) / columns
		  
		  Var y As Double = kGap
		  Var rowHeight As Double = 0
		  For i As Integer = 0 To mTitles.LastIndex
		    Var column As Integer = i Mod columns
		    If column = 0 And i > 0 Then
		      y = y + rowHeight + 24
		      rowHeight = 0
		    End If
		    Var cardHeight As Double = DrawCard(g, i, kGap + column * (columnWidth + kGap), y, columnWidth)
		    If cardHeight > rowHeight Then rowHeight = cardHeight
		  Next
		End Sub
	#tag EndEvent


	#tag Method, Flags = &h21, Description = 41646473206F6E6520746578742E20737472697020616E64206D61726B7320646573637269626520697473206469616772616D20616E642061726520656D70747920696620697420686173206E6F6E652E
		Private Sub AddCard(title As String, body As String, strip As String = "", marks As String = "")
		  mTitles.Add(title)
		  mBodies.Add(body)
		  mStrips.Add(strip)
		  mMarks.Add(marks)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 5468652072756C6573206F66207468652067616D652E
		Private Sub AddRules()
		  AddCard("King", "One square either way, never into check.", "...K...", "..o.o..")
		  AddCard("Rook", "Slides any distance until something blocks it.", "...R...", "ooo.ooo")
		  AddCard("Knight", "Leaps exactly two or three squares, over anything in between.", "...N...", "oo...oo")
		  AddCard("Bishop", "Slides any distance along its own color, passing over anything on the other color. Only a piece on its own color blocks it, and that includes your own pieces.", "..B....", "o...o.o")
		  AddCard("Pawn", "One square forward, and captures the same way. Becomes a rook on the far end square.", "...P...", "....o..")
		  AddCard("Captures and drops", "Take a piece and it goes into your reserve in your color. Instead of moving, you may drop a reserve piece on any empty square, even to give check or checkmate. A pawn can't be dropped on the far end square.")
		  AddCard("Winning", "Checkmate wins. There is no stalemate: if you have no legal move, you lose. The same position three times is a draw.")
		  AddCard("Attack marks", "A red edge means the opponent could capture there next move with a piece already on the board. Drops aren't marked.")
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 54686520737472617465677920746970732E
		Private Sub AddTips()
		  AddCard("1. Fear the knight most", "You can block a rook's check by dropping a piece in between, but nothing blocks a knight. You have to capture it or move the king. Before each move, look at the squares 2 and 3 away from your king and ask whether a knight could land there.", "K..n...", "..!!...")
		  AddCard("2. Give your king some air", "It starts in the corner with your own rook on its only exit. A knight check you can't capture is then immediate checkmate. The same is true for your opponent.", "KR.n...", "!......")
		  AddCard("3. Watch your king's color", "Each bishop starts on the enemy king's color, and only pieces on that color block it. White's shields at the start are the knight on 3 and the pawn on 5. Black's are the knight on 12 and the pawn on 10. Move both off that color and the line to your king is open. One step sideways escapes a bishop's check, if that square is free and safe.", "K...b..", "..!....")
		  AddCard("4. Count what a trade gives away", "Every piece you lose comes back as a drop on any empty square. Before trading, ask who can use their new piece first. Giving up a knight near your own king is especially risky.")
		  AddCard("5. Save your drops for checks", "A piece in reserve threatens every empty square at once. It's often strongest when it lands with check, because your opponent has to respond and you keep the initiative.")
		  AddCard("First moves", "As White, avoid opening with knight 3-6 or bishop 4x10. Those two lost nearly every computer test game. White's other three first moves, bishop 4-6, bishop 4-8 and pawn 5-6, held up about evenly.")
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4472617773206F6E652074657874207769746820697473206469616772616D2C20616E642072657475726E7320697473206865696768742E
		Private Function DrawCard(g As Graphics, cardIndex As Integer, x As Double, y As Double, cardWidth As Double) As Double
		  Var textY As Double = y
		  
		  If mStrips(cardIndex) <> "" Then
		    DrawStrip(g, mStrips(cardIndex), mMarks(cardIndex), x, textY, cardWidth)
		    textY = textY + cardWidth / 7 + 8
		  End If
		  
		  g.DrawingColor = Theme.Ink
		  g.FontSize = 16
		  g.Bold = True
		  g.DrawText(mTitles(cardIndex), x, textY + 18)
		  
		  g.FontSize = 14
		  g.Bold = False
		  g.DrawText(mBodies(cardIndex), x, textY + 40, cardWidth)
		  Return textY - y + 28 + g.TextHeight(mBodies(cardIndex), cardWidth)
		End Function
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 44726177732061206469616772616D206F66203720737175617265732E
		Private Sub DrawStrip(g As Graphics, strip As String, marks As String, x As Double, y As Double, stripWidth As Double)
		  Var size As Double = stripWidth / 7
		  For i As Integer = 0 To 6
		    Var cellX As Double = Floor(x + i * size)
		    Var cellWidth As Double = Floor(x + (i + 1) * size) - cellX
		    g.DrawingColor = Theme.SquareColor(i)
		    g.FillRectangle(cellX, y, cellWidth, size)
		    Theme.DrawPiece(g, Engine.PieceFromLetter(strip.Middle(i, 1)), cellX + 1, y + 1, size - 2)
		  
		    Select Case marks.Middle(i, 1)
		    Case "o"
		      Theme.DrawDot(g, cellX + cellWidth / 2, y + size / 2, size * 0.4)
		    Case "!"
		      g.DrawingColor = Theme.Danger
		      Theme.DrawFrame(g, cellX, y, cellWidth, size, 4)
		    End Select
		  Next
		  g.DrawingColor = Theme.Dark
		  Theme.DrawFrame(g, Floor(x) - 2, y - 2, Floor(x + stripWidth) - Floor(x) + 4, size + 4, 2)
		End Sub
	#tag EndMethod


	#tag Note, Name = About
		Draws the rules or the strategy tips as a grid of short texts. Some have a
		diagram: a strip of 7 squares above the text.
		
		A diagram is written as two strings of 7 characters. The first has the pieces
		as in ChessGame.kSetup. The second has the marks: o is a dot where a piece
		can go, and ! is a red outline.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h0, Description = 5472756520666F722074686520737472617465677920746970732C2046616C736520666F72207468652072756C65732E
		ShowTips As Boolean = False
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mBodies() As String
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mMarks() As String
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mStrips() As String
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mTitles() As String
	#tag EndProperty


	#tag Constant, Name = kGap, Type = Double, Dynamic = False, Default = \"32", Scope = Private
	#tag EndConstant


	#tag ViewBehavior
		#tag ViewProperty
			Name="Name"
			Visible=true
			Group="ID"
			InitialValue=""
			Type="String"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Index"
			Visible=true
			Group="ID"
			InitialValue=""
			Type="Integer"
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
			Name="Left"
			Visible=true
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Top"
			Visible=true
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Width"
			Visible=true
			Group="Position"
			InitialValue="100"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Height"
			Visible=true
			Group="Position"
			InitialValue="100"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="LockLeft"
			Visible=true
			Group="Position"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="LockTop"
			Visible=true
			Group="Position"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="LockRight"
			Visible=true
			Group="Position"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="LockBottom"
			Visible=true
			Group="Position"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="TabIndex"
			Visible=true
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="TabStop"
			Visible=true
			Group="Position"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="AllowAutoDeactivate"
			Visible=true
			Group="Appearance"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Enabled"
			Visible=true
			Group="Appearance"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Tooltip"
			Visible=true
			Group="Appearance"
			InitialValue=""
			Type="String"
			EditorType="MultiLineEditor"
		#tag EndViewProperty
		#tag ViewProperty
			Name="Visible"
			Visible=true
			Group="Appearance"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="AllowFocus"
			Visible=true
			Group="Behavior"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="AllowTabs"
			Visible=true
			Group="Behavior"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Transparent"
			Visible=true
			Group="Behavior"
			InitialValue="True"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Backdrop"
			Visible=false
			Group="Appearance"
			InitialValue=""
			Type="Picture"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="AllowFocusRing"
			Visible=false
			Group="Appearance"
			InitialValue=""
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="TabPanelIndex"
			Visible=false
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="ShowTips"
			Visible=true
			Group="Behavior"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
	#tag EndViewBehavior
End Class
#tag EndClass
