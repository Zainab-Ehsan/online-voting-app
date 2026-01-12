import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../services/auth_service.dart';
import '../../../services/election_service.dart';
import 'election_vote_screen.dart';

class UserDashboard extends StatelessWidget {
  const UserDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.2),
      appBar: AppBar(
        title: const Text('Voting Portal'),
        actions: [
          IconButton(
            onPressed: () => AuthService.signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (context, userSnap) {
          if (!userSnap.hasData) return const Center(child: CircularProgressIndicator());

          final userData = userSnap.data!.data() ?? {};
          final hasVoted = (userData['hasVoted'] ?? false) as bool;

          return CustomScrollView(
            slivers: [
              // --- ELIGIBILITY HERO SECTION ---
              SliverToBoxAdapter(
                child: _buildEligibilityHeader(context, hasVoted, userData),
              ),

              // --- LIVE POLLS SECTION ---
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    hasVoted ? 'Past Activity' : 'Available Elections',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: ElectionService.electionsStream(status: 'open'),
                builder: (context, electionSnap) {
                  if (!electionSnap.hasData) {
                    return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
                  }

                  final docs = electionSnap.data!.docs;

                  if (docs.isEmpty) {
                    return const SliverFillRemaining(
                      child: Center(child: Text('No active elections at this time.')),
                    );
                  }

                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final d = docs[i];
                        final data = d.data();
                        return _buildElectionCard(context, d.id, data, hasVoted, uid);
                      },
                      childCount: docs.length,
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEligibilityHeader(BuildContext context, bool hasVoted, Map userData) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: hasVoted ? Colors.green.shade700 : theme.colorScheme.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white24,
            child: Icon(
              hasVoted ? Icons.verified_user_rounded : Icons.how_to_vote_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasVoted ? 'Your Vote counts!' : 'Cast Your Vote',
            style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            hasVoted 
              ? 'You have successfully participated in the current election cycle.'
              : 'Please select an active poll below to participate.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildElectionCard(BuildContext context, String id, Map data, bool hasVoted, String uid) {
    final theme = Theme.of(context);
    final title = data['title'] ?? 'Untitled';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text('Verified Official Poll'),
          trailing: hasVoted 
            ? const Icon(Icons.check_circle, color: Colors.green)
            : Icon(Icons.arrow_forward_ios_rounded, color: theme.colorScheme.primary, size: 18),
          onTap: hasVoted 
            ? null 
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ElectionVoteScreen(electionId: id, userId: uid),
                ),
              ),
        ),
      ),
    );
  }
}