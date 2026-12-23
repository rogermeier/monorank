#tag Class
Protected Class GameCanvas
Inherits DesktopCanvas
	#tag Event
		Function MouseDown(x As Integer, y As Integer) As Boolean
		  If Game = Nil Then Return False
		  UpdateLayout
		  
		  If y >= mBoardTop And y < mBoardTop + mCellHeight Then
		    Var square As Integer = Floor(x / mCellWidth)
		    If square >= 0 And square <= Engine.kLastSquare Then RaiseEvent SquareClicked(square)
		    Return True
		  End If
		  
		  If y >= mReserveTop And y < mReserveTop + kButtonHeight Then
		    Var side As Integer = Game.Position.SideToMove
		    For kind As Integer = Engine.kPawn To Engine.kRook
		      If Game.Position.Reserve(Engine.ReserveIndex(side), kind) > 0 Then
		        Var buttonX As Double = ReserveX(side, kind)
		        If x >= buttonX And x < buttonX + kButtonWidth Then
		          RaiseEvent ReserveClicked(kind)
		          Return True
		        End If
		      End If
		    Next
		  End If
		  Return True
		End Function
	#tag EndEvent

	#tag Event
		Sub Paint(g As Graphics, areas() As Rect)
		  #Pragma Unused areas
		  
		  g.DrawingColor = Theme.Ground
		  g.FillRectangle(0, 0, g.Width, g.Height)
		  If Game = Nil Then Return
		  UpdateLayout
		  
		  g.FontName = "System"
		  g.FontSize = 20
		  g.Bold = True
		  g.DrawingColor = Theme.Ink
		  g.DrawText(Game.StatusText, kMargin, 34)
		  
		  DrawBoard(g)
		  DrawReserve(g, Engine.kWhite)
		  DrawReserve(g, Engine.kBlack)
		  DrawMoveList(g)
		End Sub
	#tag EndEvent


	#tag Method, Flags = &h21, Description = 576F726B73206F75742077686572652065766572797468696E6720676F65732C2066726F6D207468652073697A65206F66207468652063616E7661732E
		Private Sub UpdateLayout()
		  mCellWidth = Self.Width / (Engine.kLastSquare + 1)
		  mBoardTop = 50 + kEdge
		  
		  // Squares are a bit taller than wide, but leave room for what is below.
		  mCellHeight = mCellWidth * 1.35
		  Var available As Double = Self.Height - mBoardTop - kEdge - 150
		  If mCellHeight > available Then mCellHeight = available
		  If mCellHeight < 50 Then mCellHeight = 50
		  mReserveTop = mBoardTop + mCellHeight + kEdge + 34
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 546865206C6566742065646765206F662061207265736572766520627574746F6E2E205768697465277320737461727420617420746865206C65667420616E6420426C61636B277320656E64206174207468652072696768742E
		Private Function ReserveX(side As Integer, kind As Integer) As Double
		  Var owner As Integer = Engine.ReserveIndex(side)
		  Var before As Integer = 0
		  Var total As Integer = 0
		  For k As Integer = Engine.kPawn To Engine.kRook
		    If Game.Position.Reserve(owner, k) > 0 Then
		      If k < kind Then before = before + 1
		      total = total + 1
		    End If
		  Next
		  If side > 0 Then Return kMargin + before * (kButtonWidth + kButtonGap)
		  Return Self.Width - kMargin - (total - before) * (kButtonWidth + kButtonGap) + kButtonGap
		End Function
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 447261777320746865203134207371756172657320776974682074686569722070696563657320616E64206D61726B732E
		Private Sub DrawBoard(g As Graphics)
		  g.DrawingColor = Theme.Dark
		  g.FillRectangle(0, mBoardTop - kEdge, g.Width, mCellHeight + 2 * kEdge)
		  
		  // The squares the highlighted piece can go to.
		  Var isTarget() As Boolean
		  isTarget.ResizeTo(Engine.kLastSquare)
		  For Each packedMove As Integer In Game.ActiveMoves
		    isTarget(Engine.MoveTarget(packedMove)) = True
		  Next
		  
		  // Attack marks show what the player's opponent attacks. With two players,
		  // that is the opponent of whoever is to move.
		  Var viewer As Integer = Game.PlayerSide
		  If viewer = 0 Then viewer = Game.Position.SideToMove
		  Var attacked() As Boolean = Game.Position.AttackedSquares(-viewer)
		  
		  Var lastSource As Integer = -1
		  Var lastTarget As Integer = -1
		  If Game.History.Count > 0 Then
		    lastSource = Engine.MoveSource(Game.History(Game.History.LastIndex))
		    lastTarget = Engine.MoveTarget(Game.History(Game.History.LastIndex))
		  End If
		  
		  Var side As Integer = Game.Position.SideToMove
		  Var inCheck As Boolean = Game.Position.IsInCheck(side)
		  
		  For square As Integer = 0 To Engine.kLastSquare
		    // Whole pixels, so that no gaps show between the squares.
		    Var x As Double = Floor(square * mCellWidth)
		    Var cellWidth As Double = Floor((square + 1) * mCellWidth) - x
		    Var y As Double = mBoardTop
		    Var piece As Integer = Game.Position.Board(square)
		  
		    g.DrawingColor = Theme.SquareColor(square)
		    If inCheck And piece = Engine.kKing * side Then g.DrawingColor = Theme.Danger
		    g.FillRectangle(x, y, cellWidth, mCellHeight)
		  
		    If square = Game.ActiveSquare Then
		      g.DrawingColor = Theme.Accent
		      Theme.DrawFrame(g, x, y, cellWidth, mCellHeight, 5)
		    ElseIf square = lastSource Or square = lastTarget Then
		      g.DrawingColor = Theme.LastMove
		      Theme.DrawFrame(g, x, y, cellWidth, mCellHeight, 4)
		    End If
		  
		    If ShowAttacks And attacked(square) Then
		      g.DrawingColor = &cFFFFFF
		      g.FillRectangle(x, y, cellWidth, 11)
		      g.DrawingColor = Theme.Danger
		      g.FillRectangle(x, y, cellWidth, 9)
		    End If
		  
		    Var size As Double = cellWidth * 0.88
		    If size > mCellHeight * 0.75 Then size = mCellHeight * 0.75
		    If piece <> 0 Then
		      Theme.DrawPiece(g, piece, x + (cellWidth - size) / 2, y + (mCellHeight - size) / 2, size)
		    End If
		  
		    If isTarget(square) And piece <> 0 Then
		      g.DrawingColor = Theme.Accent
		      Theme.DrawFrame(g, x + 4, y + 4, cellWidth - 8, mCellHeight - 8, 5)
		    ElseIf isTarget(square) Then
		      Theme.DrawDot(g, x + cellWidth / 2, y + mCellHeight / 2, cellWidth * 0.32)
		    End If
		  
		    g.FontSize = 11
		    g.Bold = True
		    g.DrawingColor = &c5A5046
		    If square Mod 2 = 1 Then g.DrawingColor = &cFFFFFF
		    g.DrawText(Str(square + 1), x + 7, y + mCellHeight - 7)
		  Next
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4472617773206F6E652073696465277320726573657276653A20697473207469746C6520616E64206120627574746F6E2077697468206120636F756E7420666F722065616368206B696E64206F662070696563652E
		Private Sub DrawReserve(g As Graphics, side As Integer)
		  Var title As String = Engine.SideName(side) + "'s reserve"
		  Var owner As Integer = Engine.ReserveIndex(side)
		  Var isTheirTurn As Boolean = Game.Position.SideToMove = side
		  Var isEmpty As Boolean = True
		  
		  For kind As Integer = Engine.kPawn To Engine.kRook
		    Var count As Integer = Game.Position.Reserve(owner, kind)
		    If count > 0 Then
		      isEmpty = False
		      Var x As Double = ReserveX(side, kind)
		      If isTheirTurn And Game.ActiveDrop = kind Then
		        g.DrawingColor = Theme.Accent
		        g.FillRoundRectangle(x - 4, mReserveTop - 4, kButtonWidth + 8, kButtonHeight + 8, 14, 14)
		      End If
		      g.DrawingColor = Theme.Dark
		      g.FillRoundRectangle(x, mReserveTop, kButtonWidth, kButtonHeight, 10, 10)
		      g.DrawingColor = Theme.ReserveButton
		      g.FillRoundRectangle(x + 2, mReserveTop + 2, kButtonWidth - 4, kButtonHeight - 4, 8, 8)
		      Theme.DrawPiece(g, kind * side, x + 6, mReserveTop + 5, 40)
		      g.FontSize = 15
		      g.Bold = True
		      g.DrawingColor = Theme.Dark
		      g.DrawText(Str(count), x + 54, mReserveTop + 31)
		    End If
		  Next
		  
		  g.FontSize = 14
		  g.Bold = False
		  g.DrawingColor = Theme.Ink
		  DrawAtSide(g, title, side, mReserveTop - 12)
		  If isEmpty Then DrawAtSide(g, "Empty", side, mReserveTop + 22)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4472617773207465787420617420746865206C65667420666F72205768697465206F722061742074686520726967687420666F7220426C61636B2E
		Private Sub DrawAtSide(g As Graphics, message As String, side As Integer, y As Double)
		  Var x As Double = kMargin
		  If side < 0 Then x = g.Width - kMargin - g.TextWidth(message)
		  g.DrawText(message, x, y)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 447261777320746865206D6F7665206C6973742C206C656176696E67206F757420746865206561726C69657374206D6F766573206966207468657920646F6E277420616C6C206669742E
		Private Sub DrawMoveList(g As Graphics)
		  If Game.Notation.Count = 0 Then Return
		  g.FontSize = 14
		  g.Bold = False
		  g.DrawingColor = Theme.Ink
		  
		  Var listTop As Double = mReserveTop + kButtonHeight + 26
		  Var wrapWidth As Double = g.Width - 2 * kMargin
		  Var firstEntry As Integer = 0
		  While firstEntry + 2 < Game.Notation.Count
		    If listTop + g.TextHeight(Game.MoveListText(firstEntry), wrapWidth) <= g.Height Then Exit
		    firstEntry = firstEntry + 2
		  Wend
		  g.DrawText(Game.MoveListText(firstEntry), kMargin, listTop, wrapWidth)
		End Sub
	#tag EndMethod


	#tag Hook, Flags = &h0, Description = 412072657365727665207069656365206F6620746865207369646520746F206D6F76652077617320636C69636B65642E
		Event ReserveClicked(kind As Integer)
	#tag EndHook

	#tag Hook, Flags = &h0, Description = 4120737175617265206F662074686520626F6172642077617320636C69636B65642C203020746F2031332E
		Event SquareClicked(square As Integer)
	#tag EndHook


	#tag Note, Name = About
		Draws the whole game: the message, the board, both reserves and the move
		list. It reads everything from Game and changes nothing. Clicks are passed on
		through the SquareClicked and ReserveClicked events.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h0, Description = 5468652067616D6520746F2073686F772E
		Game As ChessGame
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 5768657468657220746F206D61726B20746865207371756172657320746865206F70706F6E656E742061747461636B732E
		ShowAttacks As Boolean = False
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 546865206C61796F75742C20776F726B6564206F7574206279205570646174654C61796F75742E
		Private mBoardTop As Double
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mCellHeight As Double
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mCellWidth As Double
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mReserveTop As Double
	#tag EndProperty


	#tag Constant, Name = kButtonGap, Type = Double, Dynamic = False, Default = \"8", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kButtonHeight, Type = Double, Dynamic = False, Default = \"50", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kButtonWidth, Type = Double, Dynamic = False, Default = \"78", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kEdge, Type = Double, Dynamic = False, Default = \"8", Scope = Private, Description = 54686520686569676874206F6620746865206461726B207374726970732061626F766520616E642062656C6F772074686520626F6172642E
	#tag EndConstant

	#tag Constant, Name = kMargin, Type = Double, Dynamic = False, Default = \"20", Scope = Private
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
			Name="ShowAttacks"
			Visible=true
			Group="Behavior"
			InitialValue="False"
			Type="Boolean"
			EditorType=""
		#tag EndViewProperty
	#tag EndViewBehavior
End Class
#tag EndClass
